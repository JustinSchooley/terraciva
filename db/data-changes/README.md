# Data changes

Each rezoning gets one numbered SQL file and the GeoPackage of features that changed.

Name both files `date_subject-detail`, for example `2026-12-11_zoning-rezoning_ord-2026-14`. Apply the SQL at work after a zoning archive snapshot.

`*.gpkg` stays ignored everywhere else. Files in this folder are the exception.

## Ordinance register

`ordinance-register.template.csv` matches `ref.ordinance` columns. `ord_type` is free text; use `rezoning`, `annexation`, `text-amendment`, `data-correction`, or `other`. The file ships with one clearly labeled **placeholder data-correction** row. Do not treat it as a real town ordinance.

Load it (password is typed, never stored):

```powershell
cd <repo>\db\data-changes
$env:PGPASSWORD = Read-Host 'Postgres password'
.\load_ordinances.ps1 -PgHost 10.1.1.70
```

Existing `ord_no` values are left unchanged. Add real rows to the CSV before loading; do not invent ordinances in migrations.
