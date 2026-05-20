CREATE DATABASE IF NOT EXISTS finserve_capital;
USE finserve_capital;

-- TABLE 1: loans
DROP TABLE IF EXISTS loans;
CREATE TABLE loans (
    loan_id             VARCHAR(20)    PRIMARY KEY,
    borrower_name       VARCHAR(100),
    loan_amount         BIGINT,
    loan_type           VARCHAR(50),
    disbursement_date   DATE,
    city                VARCHAR(50),
    state               VARCHAR(50),
    credit_score        FLOAT,
    emi_amount          FLOAT,
    tenure_months       INT,
    branch_code         VARCHAR(10),
    credit_score_flag   VARCHAR(20)
);
 
-- TABLE 2: payments
DROP TABLE IF EXISTS payments;
CREATE TABLE payments (
    payment_id              VARCHAR(20)  PRIMARY KEY,
    loan_id                 VARCHAR(20),
    emi_number              INT,
    due_date                DATE,
    payment_date            DATE,
    emi_amount_due          FLOAT,
    amount_paid             FLOAT,
    payment_mode            VARCHAR(20),
    days_overdue            INT,
    aging_bucket            VARCHAR(20),
    INDEX idx_loan_id       (loan_id),
    INDEX idx_aging_bucket  (aging_bucket),
    INDEX idx_due_date      (due_date),
    FOREIGN KEY (loan_id) REFERENCES loans(loan_id)
);
 
-- TABLE 3: agents
DROP TABLE IF EXISTS agents;
CREATE TABLE agents (
    call_id             VARCHAR(20)  PRIMARY KEY,
    loan_id             VARCHAR(20),
    borrower_phone      VARCHAR(15),
    agent_name          VARCHAR(100),
    call_date           DATE,
    call_outcome        VARCHAR(50),
    ptp_amount          FLOAT,
    ptp_date            DATE,
    loan_id_flag        VARCHAR(20),
    INDEX idx_loan_id   (loan_id),
    INDEX idx_agent     (agent_name),
    INDEX idx_outcome   (call_outcome)
);

USE finserve_capital;
SET FOREIGN_KEY_CHECKS = 0;
SET sql_mode = '';
TRUNCATE TABLE agents;
TRUNCATE TABLE payments;
TRUNCATE TABLE loans;


SELECT COUNT(*) FROM loans;
SELECT COUNT(*) FROM payments;
SELECT COUNT(*) FROM agents;