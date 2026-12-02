"""Offline checks for refresh safeguards and derived indicators."""
import importlib.util
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
import pandas as pd

spec = importlib.util.spec_from_file_location(
    "refresh", Path(__file__).resolve().parents[1] / "scripts/10_refresh_cbs.py")
refresh = importlib.util.module_from_spec(spec)
spec.loader.exec_module(refresh)

class RefreshTests(unittest.TestCase):
    def test_filter(self):
        self.assertEqual(refresh.any_of("Measure", ["A","B"]),
                         "(Measure eq 'A' or Measure eq 'B')")

    def test_audit_keeps_baseline_and_reports_revision(self):
        old = pd.DataFrame({"RegioS":["PV27","NL01"], "year":[2025,2025],
                            "value":[100.,float("nan")], "ValueAttribute":["", "Missing"]})
        new = old.copy()
        new.loc[0,"value"] = 110.
        new.loc[0,"ValueAttribute"] = "None"
        with tempfile.TemporaryDirectory() as d:
            old.to_csv(Path(d)/"old.csv", index=False)
            with patch.object(refresh,"SOURCE",Path(d)):
                summary, revisions = refresh.audit(new,"old.csv",["RegioS","year"])
                self.assertEqual(summary["revised_keys"],1)
                self.assertEqual(summary["numeric_revisions"],1)
                self.assertEqual(summary["status_revisions"],0)
                self.assertEqual(len(revisions),1)
                with self.assertRaises(ValueError):
                    refresh.audit(new.iloc[:1],"old.csv",["RegioS","year"])
                with self.assertRaises(ValueError):
                    refresh.audit(pd.concat([new,new]),"old.csv",["RegioS","year"])

    def test_missing_quarter_not_zero(self):
        price = pd.DataFrame({"RegioS":["PV27"],"year":[2025],"value":[570463.]})
        income = pd.DataFrame({"RegioS":["PV27","PV27"],"year":[2025,2025],
                               "Measure":["M000933","1050010_1"],
                               "KenmerkenVanHuishoudens":["1050010","1050010"],
                               "value":[49.1,1000.]})
        permits = pd.DataFrame({"RegioS":["PV27"]*3,"year":[2025]*3,
                                "Eigendom":["T001258"]*3,"value":[10.,20.,30.]})
        ref = pd.DataFrame({"RegioS":["PV27"],"Gemeente":["Noord-Holland"]})
        panel = refresh.build_panel(price,income,permits,ref)
        self.assertAlmostEqual(panel.price_income_ratio.iloc[0],570463/49100)
        self.assertTrue(pd.isna(panel.annual_permits.iloc[0]))
        permits = pd.concat([permits,permits.iloc[:1]],ignore_index=True)
        self.assertEqual(refresh.build_panel(price,income,permits,ref).annual_permits.iloc[0],70.)

if __name__ == "__main__":
    unittest.main()
