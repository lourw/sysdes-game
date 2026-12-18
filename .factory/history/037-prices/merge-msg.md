Record us-east-1 on-demand prices for every MVP row of the docs/07
mapping table in data/calibration.json, each with value, unit,
source URL and retrieved date.
- Covers App/Worker sizes, ALB base, RDS (incl. storage, Multi-AZ and
  replica multipliers), ElastiCache, SQS and CloudFront; non-MVP rows
  (S3, WAF, Autoscaling, Monitoring) stay out per docs/05.
- Adds tests/test_calibration.gd: schema test fails any entry lacking
  value/unit/source/retrieved, plus an AC1 guard that every MVP row
  is priced. Confirms the mapping-table sizes are no longer "to
  confirm".
