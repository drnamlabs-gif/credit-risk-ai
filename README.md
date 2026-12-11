# Credit risk AI on real consumer-lending data

**Nam H. Le** · [drnamlabs.com](https://drnamlabs.com)

What an AI team at a consumer-finance lender is asked, answered on real loan data, with every result placed next to the
number the lender already had before any model.

- **Data.** [Home Credit Default Risk on Kaggle](https://www.kaggle.com/competitions/home-credit-default-risk/data): 307,511 cash and consumer-loan applications, each linked to its credit-bureau
  history, past loans with this lender and every instalment paid: 8 tables, 58 million rows. The data is public on
  Kaggle and is not redistributed here. See [DATA.md](DATA.md) for the tables, fields and what reading the data showed, and `get_data.sh` to download it.
- **Honesty rules.**
  - Split 60/20/20 by customer. The holdout is scored once.
  - 95% intervals come from 1,000 paired bootstrap resamples.
  - Leakage checked table by table (records updated after the application date removed).
  - Economic assumptions are labelled as assumptions.
- **Scope of this repository.** Results and figures only. The code is private and can be shown on request.

## The questions and the answers

| # | Question from the business | Baseline (before any model) | Result | 
|---|---|---|---|
| 1 | Who should we lend to? | Bureau score alone: AUC 0.713. Industry scorecard: AUC 0.769 | **AUC 0.782** [0.776, 0.788] |
| 2 | How many more customers at the same risk? | Scorecard approves 72.8% at a 4% bad rate | **75.1%** approved at the same 4% bad rate |
| 3 | How much does it lower bad debt? | Approve everyone: 8.07% bad. At 75% approval: bureau score 5.02%, scorecard 4.20% | **3.98%** at 75% approval |
| 4 | Is it worth money? | Approve everyone: profit 4.76% of credit applied for (margin 10%, loss given default 60%, both assumed) | **5.78%**, i.e. **+21%** profit (scorecard 5.66%) |
| 5 | How much capital does the book need? | Scorecard book (same 75% approval): expected loss 2.36% | **2.24%** (−6.4%). Simulated 99.9% loss within **1.3%** of the Basel IRB formula. Realised holdout loss at the 64th percentile of the simulation |
| 6 | Which overdue customers should collectors call first? | Business rule (restructured loans first, then by amount): calling 20% covers 69.8% of money at risk | **85.6%** covered (+15.9 pp [12.4, 19.5]) |
| 7 | How many calls for 80% of money at risk? | Business rule 35% of cases, largest amount first 57% | **11%** of cases (about **70% fewer calls**) |
| 8 | Do roll-rate tables tell the whole story? | Standard roll-rate matrix (assumes only the current bucket matters) | **No.** History adds information: log-loss gain 0.030 [0.026, 0.034]. Freshly late customers recover next month 64% of the time; those late for a second month, 42% |
| 9 | How fast do late customers recover? | (none) | 62% within 1 month, 81% within 2, 91% within 4 |
| 10 | Can analysts ask questions in Vietnamese without the AI inventing numbers? | Same local model with tools but no verification layer: 17/23 answers fully grounded | **23/23** answers fully grounded, 23/23 correct tool use, context kept across long conversations. Runs on one local GPU, so customer data never leaves the machine |
| 11 | Does a model trained on 2019 still rank customers in 2020, through the COVID shock? *(2024 data)* | Scorecard trained once: mean weekly Gini 0.575 (AUC 0.783) | **0.696** (AUC 0.851), +0.122 [0.113, 0.131]. **No downward trend.** Competition stability score 0.681 vs 0.552 |
| 12 | Is the predicted default rate still right? | Observed bad rate per month | Ranking held but **the level broke**: the model trained once under-predicts by 12% in Jan–Mar 2020, then over-predicts by **41%** in May–Oct 2020. Monthly retraining cuts the over-prediction to 12% |
| 13 | Is monthly retraining worth it? | Model trained once | Labels on time: +0.017 Gini [0.014, 0.020]. Labels 3 months late: only +0.004 [0.000, 0.007], and calibration no better than never retraining. **The label lag decides the value** |
| 14 | Would standard monitoring have caught the data problems? | Score PSI (industry default, warn at 0.1) | **No.** A bureau feed stopped in Oct–Nov 2019 (10 features, including a top-5 one) and a tax-registry source switched in Apr 2020; score PSI never passed 0.06. Field-availability checks flag both in the first month. Cost here: no measurable loss (+0.001 [−0.002, 0.004] Gini when retrained without the dead fields), because the model degraded gracefully |

## 1–4. Approval: risk and money

![approval](figs/approval_models.png)

![money](figs/money_and_bad_rate.png)

**Reading:**
- The model adds little profit when margins are wide: at a 20% margin, 14.39% against 14.01% for approving everyone.
- It matters most when margins are thin, which is where consumer finance is heading.
- Interest markups were measured from the lender's own past contracts: median about 41% over the life of a cash loan
  and 20% for a consumer loan.

## 5. Portfolio risk and capital

![portfolio](figs/portfolio_risk.png)

## 6–9. Collections

![collections](figs/collections_coverage.png)

**Decision point.** Day 5 after a missed due date, using only information known on day 5. The outcome is whether the
instalment is still unpaid on day 30. Of 224,238 such cases, 4.03% roll to 30+ days.

**Three findings from reading the data before modelling:**
1. Most "rolls" in the raw labels are tiny leftover amounts. They were excluded from the population.
2. Habitual late payers cure **more** often than first-time late payers (6.6% vs 11.8% roll), so "call the usual
   suspects" is no better than random.
3. Instalments beyond the original contract term roll 53% of the time (vs 1.5%). This went into the business-rule
   baseline so the comparison stays fair. On loans still within their term the model's lead grows to
   +18.5 pp [14.7, 23.2].

**Limit:** covering money at risk is not the same as recovering it. Measuring recovery needs call logs and a
no-call control group.

## 10. Vietnamese risk-analyst assistant

A local language model (36B, runs on one workstation GPU) answers risk questions in Vietnamese through tools over
the models above. Every number in an answer is checked automatically against the tool outputs before it reaches the
user.

| Configuration | Correct tool | Fully grounded answers | Median latency |
|---|---|---|---|
| Base | 22/23 | 17/23 | 5.7 s |
| + verification layers | 22/23 | 22/23 | 5.7 s |
| + reasoning mode | **23/23** | **23/23** (first draft) | 10 s |

- The 23 turns (development set; a sealed test set is next) include multi-turn conversations, one long enough to force context compression.
- When asked for data the tools do not have (net profit, interest rates), the agent says so instead of inventing a
  figure.

## 11–14. Model monitoring through a real shock (Home Credit 2024 data)

**Data.** [Home Credit Credit Risk Model Stability](https://www.kaggle.com/competitions/home-credit-credit-risk-model-stability/data)
on Kaggle:
- 1,526,659 applications with decision dates from January 2019 to October 2020 (92 weeks); bad rate 3.14%.
- Bureau, tax-registry, deposit and earlier-application tables: 32 files.

**Split by time:**
- Train on January–October 2019.
- Stop early on October–December 2019.
- Test on every week after that, through October 2020.

**Read before modelling:**
- Bad rate climbed from 2.6% to 4.7% by February 2020.
- Volume collapsed from about 60,000 a month to 8,300 in April 2020, and the bad rate fell to about 2.2%. Tighter
  approval and payment holidays both fit this pattern; the data cannot tell them apart.
- Fields that encode the calendar (days since the bureau refresh, absolute years) were removed. Otherwise a model
  learns the date instead of the customer.
- Dates after the decision date were set to missing.
- Gender is not used.

![monitoring](figs/monitoring_2020.png)

**Reading:**
- **Ranking survived the shock; the probability level did not.** A lender that prices loans or sets provisions from
  this PD would have over-provisioned by about 40% through mid-2020 while every ranking dashboard looked fine.
- **Monthly retraining only helps when outcomes arrive fast.** With a 3-month delay in knowing who defaulted, it
  chases the shock after it has passed (orange line).
- **A score-level PSI dashboard missed two data-feed changes that per-field availability checks catch immediately.**

## Next

- Macro stress scenarios on loan-level performance data spanning 1999–2025.

---
© Nam H. Le. Results may be cited with attribution.
