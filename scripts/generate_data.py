import pandas as pd
import numpy as np
import random
from datetime import datetime, timedelta
import os

# Seed for reproducibility
np.random.seed(42)
random.seed(42)

# Output path - change this to your raw_data folder path
OUTPUT_PATH = r"C:\Users\prianka\OneDrive\Desktop\FinServe_Capital_Project\raw_data"
os.makedirs(OUTPUT_PATH, exist_ok=True)

# ─────────────────────────────────────────
# HELPER DATA
# ─────────────────────────────────────────

CITIES_CLEAN = [
    "Mumbai", "Delhi", "Bengaluru", "Hyderabad", "Chennai",
    "Pune", "Ahmedabad", "Jaipur", "Lucknow", "Bhopal",
    "Indore", "Nagpur", "Surat", "Kanpur", "Patna"
]

CITY_MESSY_MAP = {
    "Mumbai":    ["Mumbai", "mumbai", "MUMBAI", "Mum.", "mumbai "],
    "Delhi":     ["Delhi", "delhi", "DELHI", "New Delhi", "delhi "],
    "Bengaluru": ["Bengaluru", "Bangalore", "bangalore", "BANGALORE", "Bengaluru "],
    "Hyderabad": ["Hyderabad", "hyderabad", "HYDERABAD", "Hyd", "hyderabad "],
    "Chennai":   ["Chennai", "chennai", "CHENNAI", "Madras", "chennai "],
    "Pune":      ["Pune", "pune", "PUNE", "Pune ", "pune "],
    "Ahmedabad": ["Ahmedabad", "ahmedabad", "AHMEDABAD", "Ahemdabad", "ahmedabad "],
    "Jaipur":    ["Jaipur", "jaipur", "JAIPUR", "Jaipure", "jaipur "],
    "Lucknow":   ["Lucknow", "lucknow", "LUCKNOW", "Lko", "lucknow "],
    "Bhopal":    ["Bhopal", "bhopal", "BHOPAL", "Bhopal ", "bhopal "],
    "Indore":    ["Indore", "indore", "INDORE", "Indore ", "indore "],
    "Nagpur":    ["Nagpur", "nagpur", "NAGPUR", "Nagpur ", "nagpur "],
    "Surat":     ["Surat", "surat", "SURAT", "Surat ", "surat "],
    "Kanpur":    ["Kanpur", "kanpur", "KANPUR", "Kanpur ", "kanpur "],
    "Patna":     ["Patna", "patna", "PATNA", "Patna ", "patna "],
}

STATE_MAP = {
    "Mumbai": "Maharashtra", "Delhi": "Delhi", "Bengaluru": "Karnataka",
    "Hyderabad": "Telangana", "Chennai": "Tamil Nadu", "Pune": "Maharashtra",
    "Ahmedabad": "Gujarat", "Jaipur": "Rajasthan", "Lucknow": "Uttar Pradesh",
    "Bhopal": "Madhya Pradesh", "Indore": "Madhya Pradesh", "Nagpur": "Maharashtra",
    "Surat": "Gujarat", "Kanpur": "Uttar Pradesh", "Patna": "Bihar"
}

LOAN_TYPES = ["Personal Loan", "Business Loan", "Home Loan", "Vehicle Loan", "Education Loan"]

BRANCH_CODES = ["BR001", "BR002", "BR003", "BR004", "BR005",
                "BR006", "BR007", "BR008", "BR009", "BR010"]

AGENTS = {
    "Rahul Sharma":  ["Rahul Sharma", "Rahul S.", "R. Sharma", "rahul sharma"],
    "Priya Mehta":   ["Priya Mehta", "P. Mehta", "Priya M.", "priya mehta"],
    "Amit Verma":    ["Amit Verma", "A. Verma", "Amit V.", "amit verma"],
    "Sneha Patil":   ["Sneha Patil", "S. Patil", "Sneha P.", "sneha patil"],
    "Ravi Kumar":    ["Ravi Kumar", "R. Kumar", "Ravi K.", "ravi kumar"],
    "Anjali Singh":  ["Anjali Singh", "A. Singh", "Anjali S.", "anjali singh"],
    "Deepak Joshi":  ["Deepak Joshi", "D. Joshi", "Deepak J.", "deepak joshi"],
    "Kavita Nair":   ["Kavita Nair", "K. Nair", "Kavita N.", "kavita nair"],
}

CALL_OUTCOMES_CLEAN = ["PTP", "RNR", "Paid", "Dispute", "Callback", "Refused"]

CALL_OUTCOMES_MESSY = {
    "PTP":      ["PTP", "ptp", "P.T.P", "Ptp", "PTP "],
    "RNR":      ["RNR", "rnr", "R.N.R", "Rnr", "RNR "],
    "Paid":     ["Paid", "PAID", "paid", "Paid ", "PAID "],
    "Dispute":  ["Dispute", "DISPUTE", "dispute", "Despute", "dispute "],
    "Callback": ["Callback", "CALLBACK", "callback", "Call Back", "callback "],
    "Refused":  ["Refused", "REFUSED", "refused", "Refuse", "refused "],
}

PAYMENT_MODES = ["NEFT", "neft", "Neft", "UPI", "upi", "Upi",
                 "CASH", "cash", "Cash", "CHEQUE", "cheque", "Cheque"]


# ─────────────────────────────────────────
# HELPER FUNCTIONS
# ─────────────────────────────────────────

def random_date(start, end):
    return start + timedelta(days=random.randint(0, (end - start).days))

def format_date_messy(date):
    """Randomly return date in different formats"""
    fmt = random.choice(["DD/MM/YYYY", "MM-DD-YYYY", "YYYY-MM-DD", "DD-MM-YYYY"])
    if fmt == "DD/MM/YYYY":
        return date.strftime("%d/%m/%Y")
    elif fmt == "MM-DD-YYYY":
        return date.strftime("%m-%d-%Y")
    elif fmt == "YYYY-MM-DD":
        return date.strftime("%Y-%m-%d")
    else:
        return date.strftime("%d-%m-%Y")

def format_amount_messy(amount):
    """Sometimes add rupee symbol, sometimes not"""
    choice = random.random()
    if choice < 0.3:
        return f"₹{amount:,.0f}"
    elif choice < 0.5:
        return f"Rs.{amount:,.0f}"
    else:
        return amount


# ─────────────────────────────────────────
# FILE 1 — LOAN MASTER (8,000 rows)
# ─────────────────────────────────────────

print("Generating loan_master.xlsx ...")

NUM_LOANS = 8000
loan_ids = [f"LN{str(i).zfill(6)}" for i in range(1, NUM_LOANS + 1)]

start_date = datetime(2022, 1, 1)
end_date   = datetime(2024, 3, 31)

loans = []
for i, lid in enumerate(loan_ids):
    city_clean  = random.choice(CITIES_CLEAN)
    city_messy  = random.choice(CITY_MESSY_MAP[city_clean])
    state       = STATE_MAP[city_clean]
    loan_type   = random.choice(LOAN_TYPES) if random.random() > 0.05 else ""  # 5% blank
    disb_date   = random_date(start_date, end_date)
    credit_score = random.randint(550, 800) if random.random() > 0.08 else "NA"  # 8% NA
    tenure      = random.choice([12, 18, 24, 36, 48, 60])
    
    if loan_type == "Home Loan":
        principal = round(random.uniform(500000, 5000000), -3)
        emi       = round(principal / tenure * 1.08, 2)
    elif loan_type == "Business Loan":
        principal = round(random.uniform(200000, 2000000), -3)
        emi       = round(principal / tenure * 1.1, 2)
    else:
        principal = round(random.uniform(50000, 500000), -3)
        emi       = round(principal / tenure * 1.12, 2)

    branch = random.choice(BRANCH_CODES)
    branch_messy = branch + ("  " if random.random() < 0.2 else "")  # trailing spaces

    loans.append({
        "Loan ID":           lid,
        "Borrower Name":     f"Borrower_{i+1}",
        "Loan Amount":       format_amount_messy(principal),
        "Loan Type":         loan_type,
        "Disbursement Date": format_date_messy(disb_date),
        "City":              city_messy,
        "State":             state,
        "Credit Score":      credit_score,
        "EMI Amount":        emi,
        "Tenure Months":     tenure,
        "Branch Code":       branch_messy,
    })

df_loans = pd.DataFrame(loans)

# Inject duplicate Loan IDs — 4 duplicates
dup_indices = random.sample(range(NUM_LOANS), 4)
for idx in dup_indices:
    dup_row = df_loans.iloc[idx].copy()
    df_loans = pd.concat([df_loans, pd.DataFrame([dup_row])], ignore_index=True)

df_loans = df_loans.sample(frac=1, random_state=42).reset_index(drop=True)
df_loans.to_excel(os.path.join(OUTPUT_PATH, "loan_master.xlsx"), index=False)
print(f"  loan_master.xlsx done — {len(df_loans)} rows")


# ─────────────────────────────────────────
# FILE 2 — PAYMENT HISTORY (~60,000 rows)
# ─────────────────────────────────────────

print("Generating payment_history.xlsx ...")

payments = []
payment_id = 1

# Use only clean loan IDs for real records
real_loan_ids = [f"LN{str(i).zfill(6)}" for i in range(1, NUM_LOANS + 1)]

for lid in real_loan_ids:
    # Each loan has 6-14 EMI records
    num_emis = random.randint(6, 14)
    
    # Disbursement date approx
    disb = random_date(start_date, end_date)
    
    # Base EMI amount
    base_emi = round(random.uniform(3000, 25000), 2)
    
    for emi_num in range(1, num_emis + 1):
        due_date = disb + timedelta(days=30 * emi_num)
        
        # Payment behavior
        behavior = random.random()
        if behavior < 0.65:      # Paid on time
            paid_date  = due_date + timedelta(days=random.randint(-2, 3))
            amount_paid = base_emi
            days_overdue = max(0, (paid_date - due_date).days)
        elif behavior < 0.80:    # Late payment
            paid_date   = due_date + timedelta(days=random.randint(5, 45))
            amount_paid = base_emi
            days_overdue = (paid_date - due_date).days
        elif behavior < 0.90:    # Partial payment
            paid_date   = due_date + timedelta(days=random.randint(10, 60))
            amount_paid = round(base_emi * random.uniform(0.3, 0.8), 2)
            days_overdue = (paid_date - due_date).days
        else:                    # No payment yet
            paid_date   = None
            amount_paid = 0
            days_overdue = (datetime(2024, 6, 30) - due_date).days

        payment_mode = random.choice(PAYMENT_MODES)

        # Inject messiness
        # 1. Sometimes combine due and paid date as string
        use_combined = random.random() < 0.12
        if use_combined and paid_date:
            due_str  = due_date.strftime("%d-%b-%Y")
            paid_str = paid_date.strftime("%d-%b-%Y")
            due_col  = f"Due: {due_str} | Paid: {paid_str}"
            paid_col = ""
        else:
            due_col  = format_date_messy(due_date)
            paid_col = format_date_messy(paid_date) if paid_date else ""

        # 2. Sometimes inject negative amount paid
        if random.random() < 0.03:
            amount_paid = -abs(amount_paid)

        # 3. Slightly wrong days_overdue in some rows
        if random.random() < 0.1:
            days_overdue = days_overdue + random.randint(-5, 10)

        payments.append({
            "Payment ID":     f"PAY{str(payment_id).zfill(7)}",
            "Loan ID":        lid,
            "EMI Number":     emi_num,
            "Due Date":       due_col,
            "Payment Date":   paid_col,
            "EMI Amount Due": base_emi,
            "Amount Paid":    amount_paid,
            "Payment Mode":   payment_mode,
            "Days Overdue":   days_overdue,
        })
        payment_id += 1

# Ghost records — Loan IDs that don't exist in loan_master
ghost_ids = [f"LN{str(i).zfill(6)}" for i in range(99001, 99051)]
for gid in ghost_ids:
    payments.append({
        "Payment ID":     f"PAY{str(payment_id).zfill(7)}",
        "Loan ID":        gid,
        "EMI Number":     1,
        "Due Date":       "15/01/2024",
        "Payment Date":   "",
        "EMI Amount Due": round(random.uniform(3000, 15000), 2),
        "Amount Paid":    0,
        "Payment Mode":   "NEFT",
        "Days Overdue":   random.randint(30, 120),
    })
    payment_id += 1

df_payments = pd.DataFrame(payments)
df_payments = df_payments.sample(frac=1, random_state=42).reset_index(drop=True)
df_payments.to_excel(os.path.join(OUTPUT_PATH, "payment_history.xlsx"), index=False)
print(f"  payment_history.xlsx done — {len(df_payments)} rows")


# ─────────────────────────────────────────
# FILE 3 — AGENT PERFORMANCE (~20,000 rows)
# ─────────────────────────────────────────

print("Generating agent_performance.xlsx ...")

agent_names = list(AGENTS.keys())
call_records = []
call_id = 1

# Generate 20,000 call records over 6 months
call_start = datetime(2024, 1, 1)
call_end   = datetime(2024, 6, 30)

# Assign loans to agents
loans_per_agent = NUM_LOANS // len(agent_names)

for agent_idx, agent_clean in enumerate(agent_names):
    assigned_loans = real_loan_ids[
        agent_idx * loans_per_agent : (agent_idx + 1) * loans_per_agent
    ]

    # Each agent makes ~2500 calls over 6 months
    num_calls = random.randint(2300, 2700)

    for _ in range(num_calls):
        loan_id    = random.choice(assigned_loans)
        call_date  = random_date(call_start, call_end)
        outcome_clean = random.choice(CALL_OUTCOMES_CLEAN)
        outcome_messy = random.choice(CALL_OUTCOMES_MESSY[outcome_clean])

        # PTP details
        if outcome_clean == "PTP":
            ptp_amount = round(random.uniform(3000, 50000), 2)
            ptp_date   = call_date + timedelta(days=random.randint(3, 15))
            ptp_date_str = format_date_messy(ptp_date)
        else:
            ptp_amount   = "" if random.random() < 0.7 else round(random.uniform(1000, 5000), 2)
            ptp_date_str = ""

        # Agent name messiness
        agent_messy = random.choice(AGENTS[agent_clean])

        # Phone number — 30% rows have phone but no Loan ID
        has_loan_id = random.random() > 0.30
        phone = f"9{random.randint(100000000, 999999999)}"

        # Sensitive notes — some rows
        notes_options = [
            "", "", "", "",
            "Borrower mentioned job loss",
            "Borrower requested restructuring",
            "Health issue reported",
            "Call dropped multiple times",
            "Third party answered",
            "Borrower out of station",
        ]

        call_records.append({
            "Call ID":        f"CL{str(call_id).zfill(7)}",
            "Loan ID":        loan_id if has_loan_id else "",
            "Borrower Phone": phone,
            "Agent Name":     agent_messy,
            "Call Date":      format_date_messy(call_date),
            "Call Outcome":   outcome_messy,
            "PTP Amount":     ptp_amount,
            "PTP Date":       ptp_date_str,
            "Notes":          random.choice(notes_options),
        })
        call_id += 1

df_agents = pd.DataFrame(call_records)
df_agents = df_agents.sample(frac=1, random_state=42).reset_index(drop=True)
df_agents.to_excel(os.path.join(OUTPUT_PATH, "agent_performance.xlsx"), index=False)
print(f"  agent_performance.xlsx done — {len(df_agents)} rows")

print("\nSab files generate ho gayi!")
print(f"Location: {OUTPUT_PATH}")
print(f"\nSummary:")
print(f"  loan_master.xlsx     : {len(df_loans):,} rows")
print(f"  payment_history.xlsx : {len(df_payments):,} rows")
print(f"  agent_performance.xlsx: {len(df_agents):,} rows")
print(f"  Total                : {len(df_loans)+len(df_payments)+len(df_agents):,} rows")