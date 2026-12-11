WITH
-- Set the term here (Banner YYYYTT, e.g. 202608).
-- Run with F5 (Run Script) for text output, or Ctrl+Enter (Run Statement) for a grid that can be exported.
PARAMS AS (
    SELECT '202608' AS CURRENT_TERM FROM DUAL),

--Pulls credit hour total and confirmation status for students certified within the last two academic years (including a later term already on file),
--including those already certified this term, who are registered this term.
--Notes whether each student has already matched an RCC response for the current term, and if so, whether they requested a payment plan.
--Paste RCC respondent rows into RCC_RESPONDENTS below before running, and set the term in PARAMS above.
--Match is made on email, the only form-validated field. The form requires a UNCG Teams login, so every respondent address is @uncg.edu.
--RCC matching and the shared-address check read active AND inactive TEMA/EMA rows, so a response from an address that has since been deactivated still counts.
--Outreach email is the active @uncg.edu TEMA; falls back to an active EMA only if no TEMA exists.
--RCC_SUBMITTED shows whether a match was found ('Yes'/'No'). PAYMENT_PLAN_REQUESTED is NULL when RCC_SUBMITTED='No',
--or when the respondent left the payment-plan question blank.
--FLAG fires when a student's RCC match came solely from an address shared with another pidm, or when no active @uncg.edu outreach address exists.
--On a row flagged RCC MATCH ON SHARED EMAIL - VERIFY, PAYMENT_PLAN_REQUESTED is unverified too: it may be the other record owner's answer.
--LAST_TERM is the latest certification on file, so a certification already entered for a later term (e.g. spring filed before fall) shows up as LAST_TERM.
--Only students not currently cleared by Accounts Receivable are returned (NVL handles students with no SFBETRM row this term).
--Paste RCC respondent rows directly below (between the opening parenthesis and the closing one),
--each row connected to the next with UNION ALL except the very last row - no other edits needed.
--Data comes from the Responses sheet: email in column D, payment plan answer in column AA.
--Column AA holds a full sentence starting with "Yes-..." or "No-..."; the formula extracts just the
--Yes/No prefix, ignoring leading spaces, so no punctuation from the sentence text ever reaches this script.
--The range runs to row 100000 so it never needs adjusting; rows with no email are filtered out;
--a blank payment-plan answer is kept and comes through as NULL.
--Apostrophes in an address are doubled so they cannot break the script. With no responses yet,
--the formula shows a message instead of rows: leave the sample rows in place.
--
--Excel formula (single cell, spills down automatically, Excel 365 required for LET/FILTER/SEQUENCE):
--=LET(rng,Responses!D2:D100000,a,TRIM(Responses!AA2:AA100000),plan,IF(a="","",IF(LEFT(a,3)="Yes","Yes","No")),mask,rng<>"",IF(SUM(--mask)=0,"NO RESPONSES YET - leave the sample rows in place",LET(e,FILTER(SUBSTITUTE(LOWER(rng),"'","''"),mask),p,FILTER(plan,mask),n,ROWS(e),suffix,IF(SEQUENCE(n)=n,""," UNION ALL")," SELECT '"&e&"', '"&p&"' FROM DUAL"&suffix)))
--
--Select the entire spilled output and paste it in place of the two sample rows below.
-- Differs from RCC_RESPONDENTS in rcc-missing.sql: two columns (email, payment plan answer) as pasted
-- literal rows, so the trim and lowercase happen in the RCC_ROW_MATCHES join instead of here.
RCC_RESPONDENTS (EMAIL_ADDR, PAYMENT_PLAN_REQUESTED) AS (
    SELECT 'student@uncg.edu', 'Yes' FROM DUAL UNION ALL
    SELECT 'student@uncg.edu', 'No' FROM DUAL
    -- paste generated rows above this line, replacing the two sample rows.
    -- Only the very last row in the block should have no trailing UNION ALL.
),

-- Same as LAST_CERT in rcc-missing.sql.
-- Doubles as the VA population (one row per pidm ever certified) and the last cert term.
-- Deliberately not bounded to earlier terms: a certification already entered for a later term
-- (e.g. spring filed before fall) counts as the last cert and shows in LAST_TERM / LAST_BENEFIT.
LAST_CERT AS (
    SELECT SGRVETN_PIDM AS CERT_PIDM,
        MAX(SGRVETN_TERM_CODE_VA) AS LAST_TERM
    FROM SGRVETN
    GROUP BY SGRVETN_PIDM),

-- Same as SFRSTCR_SUM in rcc-missing.sql.
-- Filters to enrolled PIDMs.
SFRSTCR_SUM AS (
    SELECT SFRSTCR_PIDM,
    SUM(SFRSTCR_CREDIT_HR) AS CREDIT_HR_SUM
    FROM SFRSTCR
    WHERE SFRSTCR_TERM_CODE = (SELECT CURRENT_TERM FROM PARAMS) AND
    SFRSTCR_RSTS_CODE IN
        (SELECT STVRSTS_CODE FROM STVRSTS
        WHERE STVRSTS_INCL_SECT_ENRL = 'Y')
    GROUP BY SFRSTCR_PIDM
    HAVING SUM(SFRSTCR_CREDIT_HR) > 0),

-- Same as SHARED_ADDRESSES in rcc-missing.sql.
-- @uncg.edu addresses (active or inactive) attached to more than one pidm anywhere in Banner.
-- Inactive rows count because RCC matching includes them: an address reassigned from one student to another must still look shared.
-- Not restricted to the VA population, since the other owner could be anyone.
SHARED_ADDRESSES AS (
    SELECT TRIM(LOWER(GOREMAL_EMAIL_ADDRESS)) AS EMAIL_ADDR
    FROM GOREMAL
    WHERE GOREMAL_EMAL_CODE IN ('TEMA','EMA')
        AND TRIM(LOWER(GOREMAL_EMAIL_ADDRESS)) LIKE '%@uncg.edu'
    GROUP BY TRIM(LOWER(GOREMAL_EMAIL_ADDRESS))
    HAVING COUNT(DISTINCT GOREMAL_PIDM) > 1),

-- Same as STUDENT_EMAIL in rcc-missing.sql.
-- Outreach address per pidm: active TEMA if present, else active EMA.
-- MIN() is a formality - kept as a safety net for future terms.
STUDENT_EMAIL AS (
    SELECT GOREMAL_PIDM AS PIDM,
        COALESCE(
            MIN(DECODE(GOREMAL_EMAL_CODE,'TEMA',TRIM(LOWER(GOREMAL_EMAIL_ADDRESS)))),
            MIN(DECODE(GOREMAL_EMAL_CODE,'EMA',TRIM(LOWER(GOREMAL_EMAIL_ADDRESS))))
        ) AS EMAIL_ADDRESS
    FROM GOREMAL
    WHERE GOREMAL_EMAL_CODE IN ('TEMA','EMA')
        AND GOREMAL_STATUS_IND='A'
        AND TRIM(LOWER(GOREMAL_EMAIL_ADDRESS)) LIKE '%@uncg.edu'
    GROUP BY GOREMAL_PIDM),

-- Differs from RCC_ROW_MATCHES in rcc-missing.sql: carries the payment plan answer along, and trims and
-- lowercases the respondent address in the join, since RCC_RESPONDENTS here is pasted literal rows.
-- Every VA pidm/address pair that matched the RCC list, any status (active or inactive).
-- No @uncg.edu filter needed here: the form requires a UNCG Teams login, so respondent addresses are always @uncg.edu.
RCC_ROW_MATCHES AS (
    SELECT G.GOREMAL_PIDM AS PIDM,
        TRIM(LOWER(G.GOREMAL_EMAIL_ADDRESS)) AS EMAIL_ADDR,
        R.PAYMENT_PLAN_REQUESTED
    FROM LAST_CERT
    JOIN GOREMAL G
        ON G.GOREMAL_PIDM = LAST_CERT.CERT_PIDM
        AND G.GOREMAL_EMAL_CODE IN ('TEMA','EMA')
    JOIN RCC_RESPONDENTS R
        ON TRIM(LOWER(R.EMAIL_ADDR)) = TRIM(LOWER(G.GOREMAL_EMAIL_ADDRESS))),

-- Differs from EXCLUSIVE_MATCHES in rcc-missing.sql: GROUP BY (instead of DISTINCT) so the payment plan answer can ride along.
-- Pidms whose RCC match came from an address that is exclusively theirs - a clean match.
-- Any No wins: if matched responses disagree, the student is treated as not having requested a plan,
-- since this list is about who is at risk. Relies on 'No' sorting before 'Yes'. MIN() ignores NULL (blank answer).
EXCLUSIVE_MATCHES AS (
    SELECT RM.PIDM, MIN(RM.PAYMENT_PLAN_REQUESTED) AS PAYMENT_PLAN_REQUESTED
    FROM RCC_ROW_MATCHES RM
    WHERE NOT EXISTS (
        SELECT 1 FROM SHARED_ADDRESSES SA
        WHERE SA.EMAIL_ADDR = RM.EMAIL_ADDR)
    GROUP BY RM.PIDM),

-- Differs from SHARED_MATCHES in rcc-missing.sql: GROUP BY (instead of DISTINCT) so the payment plan answer can ride along.
-- Pidms whose RCC match came from a shared address, flagged for review.
-- Any No wins, as in EXCLUSIVE_MATCHES.
SHARED_MATCHES AS (
    SELECT RM.PIDM, MIN(RM.PAYMENT_PLAN_REQUESTED) AS PAYMENT_PLAN_REQUESTED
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
--N = danger of drop, C = 'Confirmed', a manual temporary hold, Y = 'Accepted', system officially marked good to go
    DECODE(
        SFBETRM_AR_IND,
        'N', 'None',
        'Y', 'Accepted',
        'C', 'Confirmed',
        SFBETRM_AR_IND) AS AR_STATUS,
    CREDIT_HR_SUM,
    LAST_TERM,
    STVVETC_DESC AS LAST_BENEFIT,
--Yes when the student has an RCC match of either kind (exclusive or shared); the row is kept either way.
    NVL2(COALESCE(EXCLUSIVE_MATCHES.PIDM, SHARED_MATCHES.PIDM), 'Yes', 'No') AS RCC_SUBMITTED,
--Exclusive answer if there is one; a shared match only exists when there is no exclusive one.
--On a shared match the answer is unverified (it may belong to the other record's owner) - see FLAG.
    COALESCE(EXCLUSIVE_MATCHES.PAYMENT_PLAN_REQUESTED, SHARED_MATCHES.PAYMENT_PLAN_REQUESTED) AS PAYMENT_PLAN_REQUESTED,
-- Two single-column DECODEs joined with ||; RTRIM drops the trailing '; ' so one or both flags read cleanly.
    RTRIM(
        DECODE(SHARED_MATCHES.PIDM, NULL, NULL,
            'RCC MATCH ON SHARED EMAIL - VERIFY; ') ||
        DECODE(STUDENT_EMAIL.EMAIL_ADDRESS, NULL,
            'NO UNCG EMAIL - MANUAL CHECK; '),
        '; ') AS FLAG
FROM SGRVETN
-- PARAMS has one row, so this adds and drops nothing: it only lets the SFBETRM join below compare with the term.
-- A (SELECT ... FROM PARAMS) there would be a subquery in an outer join, which Oracle refuses (ORA-01799).
CROSS JOIN PARAMS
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
    AND SFBETRM_TERM_CODE = PARAMS.CURRENT_TERM
LEFT JOIN STVVETC
    ON SGRVETN_VETC_CODE=STVVETC_CODE
LEFT JOIN SPBPERS
    ON SPBPERS_PIDM = SPRIDEN_PIDM
WHERE NVL(SFBETRM_AR_IND,'X') <> 'Y'
-- UNCG Banner term codes follow YYYYTT format (e.g. 202608 = academic year 2026, semester starting 08).
-- Subtracting 200 steps back exactly 2 academic years within the same term period (e.g. 202608 - 200 = 202408).
    AND LAST_TERM >= TO_CHAR(TO_NUMBER(PARAMS.CURRENT_TERM) - 200)
    AND SGRVETN_TERM_CODE_VA=LAST_TERM
ORDER BY SPRIDEN_LAST_NAME, SPRIDEN_FIRST_NAME;
