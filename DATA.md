# Data

**Source.** [Home Credit Default Risk](https://www.kaggle.com/competitions/home-credit-default-risk/data), a Kaggle
competition held in 2018. The data belongs to Home Credit and the competition rules do not allow it to be
redistributed, so it is not stored in this repository. To get it:

1. Accept the competition rules on Kaggle.
2. Run `bash get_data.sh`. The files land in `data/raw/`, about 2.7 GB.

## What the data is

Real applications for cash loans and consumer (point-of-sale) loans:
- Every applicant is linked to their loans at other lenders (credit bureau) and to their earlier loans with this lender.
- Every earlier loan comes with its monthly balance and every instalment that was paid.
- The currency is not stated, so all amounts are reported in "units".
- There are no calendar dates. Every time field counts days relative to the current application (negative = in the past).

```
application_{train,test}      one row per current application (SK_ID_CURR), TARGET in train
 ├─ bureau                    loans at OTHER lenders, from the credit bureau (SK_ID_BUREAU)
 │   └─ bureau_balance        monthly status of each bureau loan
 └─ previous_application      earlier applications with this lender (SK_ID_PREV)
     ├─ POS_CASH_balance      monthly snapshot of earlier POS and cash loans
     ├─ credit_card_balance   monthly snapshot of earlier credit cards
     └─ installments_payments each scheduled instalment against the actual payment
```

| Table | Rows | Columns |
|---|---:|---:|
| application_train | 307,511 | 122 (with TARGET) |
| application_test | 48,744 | 121 |
| bureau | 1,716,428 | 17 |
| bureau_balance | 27,299,925 | 3 |
| previous_application | 1,670,214 | 37 |
| POS_CASH_balance | 10,001,358 | 8 |
| credit_card_balance | 3,840,312 | 23 |
| installments_payments | 13,605,401 | 8 |
| **Total** | **58.5 M** | |

## The fields, by group

| Group | Examples | What it tells |
|---|---|---|
| Loan asked for | credit amount, annuity, goods price, contract type | Size of the loan and the repayment burden |
| Applicant | income, income type, education, occupation, family, housing | Ability to pay. Some fields (gender, age, family status) are sensitive and must not be used as customer-facing reasons |
| External scores | 3 normalised scores from outside sources | The strongest single predictors (correlation with default −0.16 to −0.18) |
| Documents and contact flags | 20 document flags, phone/email/address-match flags | Completeness and consistency of the application |
| Building | 47 averages/modes/medians of the applicant's building | Mostly missing (over 50%) |
| Bureau enquiries | number of bureau enquiries in the last hour/day/week/month/quarter/year | Credit hunger just before applying |
| Bureau history | other lenders' loans: amount, overdue, status, dates | Behaviour with other lenders |
| Lender's own history | earlier applications, approvals and refusals, terms, interest | Behaviour with this lender |
| Repayment history | monthly days past due, every instalment due vs paid | The richest behavioural signal |

## Facts checked by reading the data

- **Outcome rate.** 8.07% of applicants had payment difficulties (TARGET = 1, late on one of the first instalments).
  This is an early-delinquency event, not a 12-month default.
- **Products.** 278,232 cash loans and 29,279 revolving loans in train. Median credit 513,531 units; median income
  147,150 units; median age 43.
- **Missing data.** 41 of the 122 application columns are more than half missing.
- **Placeholder value.** "Days employed" carries a sentinel value in 55,374 rows, almost all pensioners. It means
  "not employed", not a number. That group defaults less (5.4% vs 8.7%).
- **Lateness in instalments.** 8.4% of instalments were paid late, but only 0.32% were 30+ days late, so most
  lateness is one-day noise.
- **Leakage.** A few bureau records were updated after the application date and must be removed before modelling.

## How the data was split

- Customers in `application_train` are split 60/20/20 into train, validation and holdout, stratified by outcome, with a
  fixed seed. All history tables follow the customer.
- The holdout (61,503 applications) is scored once, at the end. The Kaggle test set has no labels and is not used.
