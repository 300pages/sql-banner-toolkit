WITH
-- Set the term here (Banner YYYYTT, e.g. 202608).
-- Run with F5 (Run Script) for text output, or Ctrl+Enter (Run Statement) for a grid that can be exported.
PARAMS AS (
    SELECT '202608' AS CURRENT_TERM FROM DUAL),

--Pulls credit hour total and confirmation status for students certified within the last two academic years (including a later term already on file) who are registered this term but have not submitted an RCC for the current term.
--Paste RCC respondent emails into RCC_RESPONDENTS below (two parts) before running, and set the term in PARAMS above.
--Match is made on email, the only form-validated field. The form requires a UNCG Teams login, so every respondent address is @uncg.edu.
--RCC matching and the shared-address check read active AND inactive TEMA/EMA rows, so a response from an address that has since been deactivated still counts.
--Outreach email is the active @uncg.edu TEMA; falls back to an active EMA only if no TEMA exists. Audited 2026-08: no enrolled students lacked an active TEMA; some previously-certified students did.
--FLAG fires when a student's RCC match came solely from an address shared with another pidm, or when no active @uncg.edu outreach address exists.
--LAST_TERM is the latest certification on file, so a certification already entered for a later term (e.g. spring filed before fall) shows up as LAST_TERM.
--Paste RCC respondent emails in two parts (the query trims and lowercases them). One list takes at most 999 values:
--1,000 or more fails with ORA-00939 (tested 2026-12), so the responses are split into rows 1-999 and rows 1000-1998.
--Part 1, excel formula: ="('" & LOWER(TEXTJOIN("','", TRUE, Responses!D1:D999)) & "')"
--Part 2, excel formula: ="('" & LOWER(TEXTJOIN("','", TRUE, Responses!D1000:D1998)) & "')"
--With fewer than 999 rows, part 2's formula gives ('') - paste it or leave it; an empty value matches nobody.
RCC_RESPONDENTS AS (
    SELECT TRIM(LOWER(COLUMN_VALUE)) AS EMAIL_ADDR
    FROM TABLE(SYS.ODCIVARCHAR2LIST
-- Part 1: rows 1-999
    ('email','placeholder@uncg.edu')
    )
    UNION ALL
    SELECT TRIM(LOWER(COLUMN_VALUE))
    FROM TABLE(SYS.ODCIVARCHAR2LIST
-- Part 2: rows 1000-1998
    ('')
    )),

-- Doubles as the VA population (one row per pidm ever certified) and the last cert term.
-- Deliberately not bounded to earlier terms: a certification already entered for a later term
-- (e.g. spring filed before fall) counts as the last cert and shows in LAST_TERM / LAST_BENEFIT.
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
    WHERE SFRSTCR_TERM_CODE = (SELECT CURRENT_TERM FROM PARAMS) AND
    SFRSTCR_RSTS_CODE IN
        (SELECT STVRSTS_CODE FROM STVRSTS
        WHERE STVRSTS_INCL_SECT_ENRL = 'Y')
    GROUP BY SFRSTCR_PIDM
    HAVING SUM(SFRSTCR_CREDIT_HR) > 0),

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

-- Every VA pidm/address pair that matched the RCC list, any status (active or inactive).
-- No @uncg.edu filter needed here: the form requires a UNCG Teams login, so respondent addresses are always @uncg.edu.
-- Split into exclusive vs shared below (style choice to avoid CASE WHEN, not a performance concern).
RCC_ROW_MATCHES AS (
    SELECT G.GOREMAL_PIDM AS PIDM,
        TRIM(LOWER(G.GOREMAL_EMAIL_ADDRESS)) AS EMAIL_ADDR
    FROM LAST_CERT
    JOIN GOREMAL G
        ON G.GOREMAL_PIDM = LAST_CERT.CERT_PIDM
        AND G.GOREMAL_EMAL_CODE IN ('TEMA','EMA')
    JOIN RCC_RESPONDENTS R
        ON R.EMAIL_ADDR = TRIM(LOWER(G.GOREMAL_EMAIL_ADDRESS))),

-- Pidms whose RCC match came from an address that is exclusively theirs, safe to exclude.
EXCLUSIVE_MATCHES AS (
    SELECT DISTINCT RM.PIDM
    FROM RCC_ROW_MATCHES RM
    WHERE NOT EXISTS (
        SELECT 1 FROM SHARED_ADDRESSES SA
        WHERE SA.EMAIL_ADDR = RM.EMAIL_ADDR)),

-- Pidms whose RCC match came from a shared address, keep & flag for review.
SHARED_MATCHES AS (
    SELECT DISTINCT RM.PIDM
    FROM RCC_ROW_MATCHES RM
    JOIN SHARED_ADDRESSES SA
        ON SA.EMAIL_ADDR = RM.EMAIL_ADDR
    WHERE RM.PIDM NOT IN (SELECT PIDM FROM EXCLUSIVE_MATCHES))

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
LEFT JOIN SHARED_MATCHES
    ON SHARED_MATCHES.PIDM=SGRVETN_PIDM
LEFT JOIN SFBETRM
    ON SFBETRM_PIDM=SGRVETN_PIDM
    AND SFBETRM_TERM_CODE = PARAMS.CURRENT_TERM
LEFT JOIN STVVETC
    ON SGRVETN_VETC_CODE=STVVETC_CODE
LEFT JOIN SPBPERS
    ON SPBPERS_PIDM = SPRIDEN_PIDM
WHERE SGRVETN_TERM_CODE_VA=LAST_TERM
-- UNCG Banner term codes follow YYYYTT format (e.g. 202608 = academic year 2026, semester starting 08).
-- Subtracting 200 steps back exactly 2 academic years within the same term period (e.g. 202608 - 200 = 202408).
    AND LAST_TERM >= TO_CHAR(TO_NUMBER(PARAMS.CURRENT_TERM) - 200)
    AND SGRVETN_PIDM NOT IN
        (SELECT SGRVETN_PIDM
            FROM SGRVETN
            WHERE SGRVETN_TERM_CODE_VA = (SELECT CURRENT_TERM FROM PARAMS))
-- Only exclude students whose RCC match was exclusive to them.
-- A shared match keeps the student in the list, flagged for review instead.
    AND SGRVETN_PIDM NOT IN (SELECT PIDM FROM EXCLUSIVE_MATCHES)
ORDER BY SPRIDEN_LAST_NAME, SPRIDEN_FIRST_NAME;
