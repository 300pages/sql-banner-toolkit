--Pulls credit hour total and confirmation status for students who have previously used benefits (previous or current term).
--Notes whether each student has already matched an RCC response for the current semester, and if so, whether they requested a payment plan.
--Paste RCC respondent rows into RCC_RESPONDENTS below before running and edit current term.
--Match is made on email, the only form-validated field. Only active (STATUS_IND='A') @uncg.edu addresses are used.
--Outreach email is the active TEMA; falls back to an active EMA only if no TEMA exists.
--RCC_SUBMITTED shows whether a match was found ('Yes'/'No'). PAYMENT_PLAN_REQUESTED is NULL when RCC_SUBMITTED='No'.
--FLAG fires only when a student's RCC match came solely from an address shared with another pidm.
--Only students not currently cleared by Accounts Receivable are returned (NVL handles students with no SFBETRM row this term).

-- Edit the term code below before running.
DEFINE CURRENT_TERM = '202608'

WITH
--Paste RCC respondent rows directly below (between the opening parenthesis and the closing one),
--each row connected to the next with UNION ALL except the very last row - no other edits needed.
--Data comes from the Responses sheet: email in column D, payment plan answer in column AA.
--Column AA holds a full sentence starting with "Yes-..." or "No-..."; the formula extracts just the
--Yes/No prefix, so no punctuation from the sentence text ever reaches this script.
--The range runs to row 100000 so it never needs adjusting; blank rows are filtered out by the mask.
--
--Excel formula (single cell, spills down automatically, Excel 365 required for LET/FILTER/SEQUENCE):
--=LET(rng,Responses!D2:D100000,plan,IF(LEFT(Responses!AA2:AA100000,3)="Yes","Yes","No"),mask,(rng<>"")*(Responses!AA2:AA100000<>""),e,FILTER(LOWER(rng),mask),p,FILTER(plan,mask),n,ROWS(e),suffix,IF(SEQUENCE(n)=n,""," UNION ALL")," SELECT '"&e&"', '"&p&"' FROM DUAL"&suffix)
--
--Select the entire spilled output and paste it in place of the two sample rows below.
RCC_RESPONDENTS (EMAIL_ADDR, PAYMENT_PLAN_REQUESTED) AS (
    SELECT 'student@uncg.edu', 'Yes' FROM DUAL UNION ALL
    SELECT 'student@uncg.edu', 'No' FROM DUAL
    -- paste generated rows above this line, replacing the two sample rows.
    -- Only the very last row in the block should have no trailing UNION ALL.
),

-- Doubles as the VA population (one row per pidm ever certified) and the last cert term.
LAST_CERT AS (
    SELECT SGRVETN_PIDM AS CERT_PIDM,
        MAX(SGRVETN_TERM_CODE_VA) AS LAST_TERM
    FROM SGRVETN
    GROUP BY SGRVETN_PIDM),

-- Filters to enrolled PIDMs.
SFRSTCR_SUM AS (
    SELECT SFRSTCR_PIDM,
    SUM(SFRSTCR_CREDIT_HR) AS CREDIT_HR_SUM
    FROM SFRSTCR
    WHERE SFRSTCR_TERM_CODE=&&CURRENT_TERM AND
    SFRSTCR_RSTS_CODE IN
        (SELECT STVRSTS_CODE FROM STVRSTS
        WHERE STVRSTS_INCL_SECT_ENRL = 'Y')
    GROUP BY SFRSTCR_PIDM
    HAVING SUM(SFRSTCR_CREDIT_HR) > 0),

-- Active @uncg.edu addresses attached to more than one pidm anywhere in Banner.
-- Not restricted to the VA population, since the other owner could be anyone.
SHARED_ADDRESSES AS (
    SELECT LOWER(GOREMAL_EMAIL_ADDRESS) AS EMAIL_ADDR
    FROM GOREMAL
    WHERE GOREMAL_EMAL_CODE IN ('TEMA','EMA')
        AND GOREMAL_STATUS_IND='A'
        AND LOWER(GOREMAL_EMAIL_ADDRESS) LIKE '%@uncg.edu'
    GROUP BY LOWER(GOREMAL_EMAIL_ADDRESS)
    HAVING COUNT(DISTINCT GOREMAL_PIDM) > 1),

-- Outreach address per pidm: active TEMA if present, else active EMA.
-- MIN() is a formality - kept as a safety net for future terms.
STUDENT_EMAIL AS (
    SELECT GOREMAL_PIDM AS PIDM,
        COALESCE(
            MIN(DECODE(GOREMAL_EMAL_CODE,'TEMA',LOWER(GOREMAL_EMAIL_ADDRESS))),
            MIN(DECODE(GOREMAL_EMAL_CODE,'EMA',LOWER(GOREMAL_EMAIL_ADDRESS)))
        ) AS EMAIL_ADDRESS
    FROM GOREMAL
    WHERE GOREMAL_EMAL_CODE IN ('TEMA','EMA')
        AND GOREMAL_STATUS_IND='A'
        AND LOWER(GOREMAL_EMAIL_ADDRESS) LIKE '%@uncg.edu'
    GROUP BY GOREMAL_PIDM),

-- Every VA pidm/address pair that matched the RCC list, active rows only, carrying the payment plan answer along.
RCC_ROW_MATCHES AS (
    SELECT G.GOREMAL_PIDM AS PIDM,
        LOWER(G.GOREMAL_EMAIL_ADDRESS) AS EMAIL_ADDR,
        R.PAYMENT_PLAN_REQUESTED
    FROM LAST_CERT
    JOIN GOREMAL G
        ON G.GOREMAL_PIDM = LAST_CERT.CERT_PIDM
        AND G.GOREMAL_EMAL_CODE IN ('TEMA','EMA')
        AND G.GOREMAL_STATUS_IND='A'
    JOIN RCC_RESPONDENTS R
        ON LOWER(R.EMAIL_ADDR) = LOWER(G.GOREMAL_EMAIL_ADDRESS)),

-- Pidms whose RCC match came from an address that is exclusively theirs - a clean match.
-- GROUP BY (instead of DISTINCT) so the payment plan answer can ride along; MAX() is a deterministic
-- tiebreak only relevant if a pidm somehow matches via more than one exclusive address ('Yes' > 'No').
EXCLUSIVE_MATCHES AS (
    SELECT RM.PIDM, MAX(RM.PAYMENT_PLAN_REQUESTED) AS PAYMENT_PLAN_REQUESTED
    FROM RCC_ROW_MATCHES RM
    WHERE NOT EXISTS (
        SELECT 1 FROM SHARED_ADDRESSES SA
        WHERE SA.EMAIL_ADDR = RM.EMAIL_ADDR)
    GROUP BY RM.PIDM),

-- Pidms whose RCC match came from a shared address, flagged for review.
SHARED_MATCHES AS (
    SELECT RM.PIDM, MAX(RM.PAYMENT_PLAN_REQUESTED) AS PAYMENT_PLAN_REQUESTED
    FROM RCC_ROW_MATCHES RM
    JOIN SHARED_ADDRESSES SA
        ON SA.EMAIL_ADDR = RM.EMAIL_ADDR
    WHERE RM.PIDM NOT IN (SELECT PIDM FROM EXCLUSIVE_MATCHES)
    GROUP BY RM.PIDM)

SELECT DISTINCT SPRIDEN_ID AS STUDENT_ID,
    STUDENT_EMAIL.EMAIL_ADDRESS,
    SPRIDEN_LAST_NAME AS LEGAL_LAST_NAME,
    SPRIDEN_FIRST_NAME AS LEGAL_FIRST_NAME,
    SPBPERS_PREF_FIRST_NAME AS PREFERRED_NAME,
    SFBETRM_AR_IND,
--N = danger of drop, C = temp held, Y = officially confirmed
    DECODE(
        SFBETRM_AR_IND,
        'N', 'None',
        'Y', 'Accepted',
        'C', 'Confirmed',
        SFBETRM_AR_IND) AS AR_STATUS,
    CREDIT_HR_SUM,
    LAST_TERM,
    STVVETC_DESC AS LAST_BENEFIT,
--Notes an RCC match of either kind (exclusive or shared) instead of excluding the row.
    DECODE(EXCLUSIVE_MATCHES.PIDM, NULL,
        DECODE(SHARED_MATCHES.PIDM, NULL, 'No', 'Yes'),
        'Yes') AS RCC_SUBMITTED,
    COALESCE(EXCLUSIVE_MATCHES.PAYMENT_PLAN_REQUESTED, SHARED_MATCHES.PAYMENT_PLAN_REQUESTED) AS PAYMENT_PLAN_REQUESTED,
    DECODE(SHARED_MATCHES.PIDM, NULL, NULL,
        'RCC MATCH ON SHARED EMAIL - VERIFY') AS FLAG
FROM SGRVETN
JOIN SPRIDEN
    ON SPRIDEN_PIDM=SGRVETN_PIDM
    AND SPRIDEN_CHANGE_IND IS NULL
JOIN SFRSTCR_SUM
    ON SFRSTCR_PIDM=SGRVETN_PIDM
JOIN LAST_CERT
    ON CERT_PIDM=SGRVETN_PIDM
LEFT JOIN STUDENT_EMAIL
    ON STUDENT_EMAIL.PIDM=SGRVETN_PIDM
LEFT JOIN EXCLUSIVE_MATCHES
    ON EXCLUSIVE_MATCHES.PIDM=SGRVETN_PIDM
LEFT JOIN SHARED_MATCHES
    ON SHARED_MATCHES.PIDM=SGRVETN_PIDM
LEFT JOIN SFBETRM
    ON SFBETRM_PIDM=SGRVETN_PIDM
    AND SFBETRM_TERM_CODE=&&CURRENT_TERM
LEFT JOIN STVVETC
    ON SGRVETN_VETC_CODE=STVVETC_CODE
LEFT JOIN SPBPERS
    ON SPBPERS_PIDM = SPRIDEN_PIDM
WHERE NVL(SFBETRM_AR_IND,'X') <> 'Y'
-- UNCG Banner term codes follow YYYYTT format (e.g. 202608 = academic year 2026, semester starting 08).
-- Subtracting 200 steps back exactly 2 academic years within the same term period (e.g. 202608 - 200 = 202408).
    AND LAST_TERM >= &&CURRENT_TERM - 200
    AND SGRVETN_TERM_CODE_VA=LAST_TERM
ORDER BY SPRIDEN_LAST_NAME, SPRIDEN_FIRST_NAME;