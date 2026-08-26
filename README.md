# Patient No-Show Analysis

Analysis of 110,526 outpatient appointments (Brazil, 2016) to find what
drives patients to miss scheduled appointments, and where a clinic
should focus intervention (reminder timing, scheduling policy, or
patient outreach).

**Source data:** [Medical Appointment No Shows, Kaggle](https://www.kaggle.com/datasets/joniarroba/noshowappointments)

## Key findings

- **Overall no-show rate: 20.2%** across 110,526 appointments, with an
  average booking lead time of 10.2 days. 10.8% of appointments belong
  to "chronic no-show" patients (≥50% historical no-show rate).

- **Lead time is the dominant driver, and it isn't close.** No-show
  rate climbs almost monotonically from **4.7%** for same-day visits
  to **33.0%** for appointments booked 30+ days out (a 7x swing
  across the range, far larger than any other factor in the model).


- **Neighbourhood location is not an independent driver.** Most
  neighbourhoods sit within roughly ±3 points of the overall baseline
  once weighted by volume; apparent outliers (e.g. one neighbourhood
  at -7.7%) turn out to be low-volume (8 appointments) rather than a
  real effect. This absence of a strong geographic signal is itself
  evidence that lead time (not location) is doing the work.

- **SMS reminders are a real but secondary lever.** Same-day
  appointments never receive an SMS by construction, so a naive
  pooled comparison is confounded and misleading. Matched within
  lead-time buckets, SMS recipients booked 8+ days out show a
  meaningfully lower no-show rate (**29.4% vs 36.1%**, a ~7-point
  reduction) but that recovers less than a third of the 28-point
  climb driven by lead time itself. 
  - SMS is worth keeping, especially
  for long-lead bookings, but it's not a substitute for scheduling
  policy. This is a correlational finding, not a controlled
  experiment. Patients who receive SMS may differ from those who
  don't in other ways.

- **Practical takeaway:** minimizing unnecessary long lead times where
  scheduling allows would likely do more to reduce no-shows than any
  reminder-messaging change. Where long lead times are unavoidable,
  keep SMS reminders, particularly for 8+ day bookings. The chronic
  no-show segment (10.8% of appointments) is a separate, third lever
  worth targeted outreach independent of lead time.

## Data quality handling

The raw Kaggle export has a few known issues, fixed in
`sql/01_clean_appointments.sql`:
- 1 row with `Age = -1` (invalid) — dropped
- 5 rows where the appointment date fell before the scheduled date
  (timestamp artifact of same-day booking) — lead time floored at 0
- `Handcap` is an integer count of disabilities (0–4), not a boolean (kept as a count, with a derived boolean flag added)



## Analytical approach

The core of the SQL layer is `v_patient_appointment_sequence`, a
window-function view that turns a flat appointment log into a
per-patient sequence: visit number, prior no-show count and rate, days
since the patient's last visit, and a resulting risk segment (new /
reliable / occasional no-show / chronic no-show). This is what makes
"does this patient's history predict their next appointment?" answerable
directly in SQL.

Two supporting views (`v_noshow_rate_by_lead_time`,
`v_sms_effectiveness`) pre-aggregate the confound-sensitive metrics so
the Power BI layer builds accurate visuals without re-deriving the logic
in DAX.

## Dashboard

Two pages, built in Power BI Desktop on top of the BigQuery model above
(full PDF export: (./dashboard/noshow_dashboard.pdf)).

### Overview

![Overview page](dashboard/images/overview_page.png)

KPI strip (total appointments, no-show rate, average lead time,
chronic no-show share, SMS send rate), no-show rate by scheduled
month, and a neighbourhood table with volume-weighted deviation from
baseline. Slicers for age group, gender, and financial assistance
enrollment.

### Lead time & reminders

![Lead time and reminders page](dashboard/images/leadtime_page.png)

No-show rate by lead-time bucket (4.7% → 33.0%), and no-show rate by
lead-time bucket split by SMS status, isolating the SMS effect from
the lead-time confound described above.

