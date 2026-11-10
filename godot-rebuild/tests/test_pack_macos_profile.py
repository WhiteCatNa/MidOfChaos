"""Candidate exports must isolate user:// without changing release/source data."""
import importlib.util
from pathlib import Path
import unittest

MODULE = Path(__file__).resolve().parents[1] / 'tools/pack_macos.py'
SPEC = importlib.util.spec_from_file_location('pack_macos_under_test', MODULE)
PACK = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PACK)


class CandidateProfileTests(unittest.TestCase):
    SOURCE = (b'config_version=5\n\n[application]\nconfig/name="Game"\n'
              b'config/use_custom_user_dir=true\nconfig/custom_user_dir_name="Production"\n'
              b'\n[display]\nwindow/size/viewport_width=1280\n'
              b'config/custom_user_dir_name="unrelated setting"\n')

    def test_normal_export_is_byte_identical(self):
        effective, metadata = PACK.candidate_project_config(self.SOURCE, None)
        self.assertEqual(effective, self.SOURCE)
        self.assertIsNone(metadata)

    def test_override_preserves_unrelated_sections(self):
        effective, metadata = PACK.candidate_project_config(self.SOURCE, 'Candidate-20261108')
        expected = self.SOURCE.replace(b'config/custom_user_dir_name="Production"',
                                      b'config/custom_user_dir_name="Candidate-20261108"')
        self.assertEqual(effective, expected)
        self.assertEqual(metadata['source_user_dir'], 'Production')
        self.assertNotEqual(metadata['source_config_sha256'], metadata['effective_config_before_import_sha256'])

    def test_missing_settings_are_added_only_in_application(self):
        source = b'[application]\nconfig/name="Game"\n\n[display]\nvalue=123\n'
        effective, _ = PACK.candidate_project_config(source, 'Trial')
        application, display = effective.split(b'[display]')
        self.assertIn(b'config/use_custom_user_dir=true\n', application)
        self.assertIn(b'config/custom_user_dir_name="Trial"\n', application)
        self.assertEqual(display, b'\nvalue=123\n')

    def test_custom_mode_is_enabled_in_export_copy(self):
        source = self.SOURCE.replace(b'config/use_custom_user_dir=true', b'config/use_custom_user_dir=false')
        effective, _ = PACK.candidate_project_config(source, 'Trial')
        self.assertIn(b'config/use_custom_user_dir=true\n', effective)
        self.assertIn(b'config/use_custom_user_dir=false\n', source)

    def test_crlf_is_preserved(self):
        source = self.SOURCE.replace(b'\n', b'\r\n')
        effective, _ = PACK.candidate_project_config(source, 'Trial')
        self.assertEqual(effective.count(b'\n'), effective.count(b'\r\n'))
        self.assertEqual(effective.split(b'[display]')[1], source.split(b'[display]')[1])

    def test_unsafe_names_are_rejected(self):
        for name in ['', '.', '..', '../trial', '/tmp/trial', 'a/b', 'a\\b', ' a', 'a ', 'a b', 'a\n', 'a"b', 'a\0b', 'x' * 161]:
            with self.subTest(name=repr(name)), self.assertRaises(ValueError):
                PACK.candidate_project_config(self.SOURCE, name)

    def test_same_profile_including_case_is_rejected(self):
        for name in ['Production', 'production', 'PRODUCTION']:
            with self.subTest(name=name), self.assertRaises(ValueError):
                PACK.candidate_project_config(self.SOURCE, name)

    def test_unicode_folder_name_is_preserved(self):
        effective, _ = PACK.candidate_project_config(self.SOURCE, '潮间带候选')
        self.assertIn('config/custom_user_dir_name="潮间带候选"'.encode(), effective)

    def test_implicit_custom_profile_and_unicode_alias_are_rejected(self):
        implicit = b'[application]\nconfig/name="Trial"\nconfig/use_custom_user_dir=true\n'
        with self.assertRaises(ValueError):
            PACK.candidate_project_config(implicit, 'Trial')
        alias = self.SOURCE.replace(b'"Production"', b'"e\\u0301"')
        with self.assertRaises(ValueError):
            PACK.candidate_project_config(alias, 'é')

    def test_feature_profile_override_cannot_silently_bypass_isolation(self):
        for setting in [b'config/custom_user_dir_name.macos="Production"\n',
                        b'config/use_custom_user_dir.debug=false\n']:
            source = self.SOURCE.replace(b'\n[display]', b'\n' + setting + b'[display]')
            with self.subTest(setting=setting), self.assertRaises(ValueError):
                PACK.candidate_project_config(source, 'Trial')

    def test_duplicate_or_missing_application_settings_are_rejected(self):
        invalid = [b'[display]\nvalue=1\n', self.SOURCE + b'[application]\n',
                   self.SOURCE.replace(b'config/use_custom_user_dir=true\n',
                                       b'config/use_custom_user_dir=true\nconfig/use_custom_user_dir=false\n'),
                   self.SOURCE.replace(b'config/custom_user_dir_name="Production"\n',
                                       b'config/custom_user_dir_name="Production"\nconfig/custom_user_dir_name="Other"\n')]
        for source in invalid:
            with self.subTest(source=source), self.assertRaises(ValueError):
                PACK.candidate_project_config(source, 'Trial')


if __name__ == '__main__':
    unittest.main()
