--Outreach list: students who said on their admissions application that they intend to use VA education benefits,
--have never been VA-certified, have not requested certification for the current term, and are either registered
--for the current term or admitted for it or a later one. They may not know they need to request certification.
--Paste RCC respondent emails into RCC_RESPONDENTS below (two parts) before running and edit current term.
--A student who has submitted an RCC is left out. Match is made on email, the only form-validated field.
--The form requires a UNCG Teams login, so every respondent address is @uncg.edu.
--RCC matching and the shared-address check read active AND inactive TEMA/EMA rows, so a response from an address that has since been deactivated still counts.
--Outreach email is the active @uncg.edu TEMA; falls back to an active EMA only if no TEMA exists.
--FLAG fires when a student's RCC match came solely from an address shared with another pidm (kept, to verify),
--or when no active @uncg.edu outreach address exists (kept, to be reached another way).

-- Edit the term code below before running, then run the whole script with F5 (Run Script), not Ctrl+Enter.
-- SQL Developer substitutes &&CURRENT_TERM as the bare number (checked with SET VERIFY ON), so it is quoted wherever it is compared to a text term column.
DEFINE CURRENT_TERM = '202601'

WITH
-- Same as RCC_RESPONDENTS in rcc-missing.sql.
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

-- Differs from SFRSTCR_SUM in rcc-missing.sql: no HAVING, so a student registered for zero hours
-- shows 0 rather than empty. The WHERE below keeps hours > 0 or an admit term of the current term or later.
SFRSTCR_SUM AS (
    SELECT SFRSTCR_PIDM,
    SUM(SFRSTCR_CREDIT_HR) AS CREDIT_HR_SUM
    FROM SFRSTCR
    WHERE SFRSTCR_TERM_CODE='&&CURRENT_TERM' AND
    SFRSTCR_RSTS_CODE IN
        (SELECT STVRSTS_CODE FROM STVRSTS
        WHERE STVRSTS_INCL_SECT_ENRL = 'Y')
    GROUP BY SFRSTCR_PIDM),

-- Latest entry term with an admit decision (AI). The decision is matched on application number too,
-- so a decision on one application cannot stand in for another application for the same term.
RECENT_ADMIT AS (
    SELECT SARADAP_PIDM AS ADMIT_PIDM,
        MAX(SARADAP_TERM_CODE_ENTRY) AS ADMIT_TERM
    FROM SARADAP
    JOIN SARAPPD
        ON SARAPPD_PIDM = SARADAP_PIDM
        AND SARAPPD_TERM_CODE_ENTRY = SARADAP_TERM_CODE_ENTRY
        AND SARAPPD_APPL_NO = SARADAP_APPL_NO
    WHERE SARAPPD_APDC_CODE = 'AI'
    GROUP BY SARADAP_PIDM),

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

-- Differs from RCC_ROW_MATCHES in rcc-missing.sql: not limited to LAST_CERT, since everyone on this list
-- has never been certified and so is not in LAST_CERT. Every pidm/address pair that matched the RCC list,
-- any status (active or inactive), TEMA or EMA.
RCC_ROW_MATCHES AS (
    SELECT G.GOREMAL_PIDM AS PIDM,
        TRIM(LOWER(G.GOREMAL_EMAIL_ADDRESS)) AS EMAIL_ADDR
    FROM GOREMAL G
    JOIN RCC_RESPONDENTS R
        ON R.EMAIL_ADDR = TRIM(LOWER(G.GOREMAL_EMAIL_ADDRESS))
    WHERE G.GOREMAL_EMAL_CODE IN ('TEMA','EMA')),

-- Same as EXCLUSIVE_MATCHES in rcc-missing.sql.
-- Pidms whose RCC match came from an address that is exclusively theirs, safe to exclude.
EXCLUSIVE_MATCHES AS (
    SELECT DISTINCT RM.PIDM
    FROM RCC_ROW_MATCHES RM
    WHERE NOT EXISTS (
        SELECT 1 FROM SHARED_ADDRESSES SA
        WHERE SA.EMAIL_ADDR = RM.EMAIL_ADDR)),

-- Same as SHARED_MATCHES in rcc-missing.sql.
-- Pidms whose RCC match came from a shared address, keep & flag for review.
SHARED_MATCHES AS (
    SELECT DISTINCT RM.PIDM
    FROM RCC_ROW_MATCHES RM
    JOIN SHARED_ADDRESSES SA
        ON SA.EMAIL_ADDR = RM.EMAIL_ADDR
    WHERE RM.PIDM NOT IN (SELECT PIDM FROM EXCLUSIVE_MATCHES))

SELECT DISTINCT SPRIDEN_ID,
    STUDENT_EMAIL.EMAIL_ADDRESS,
    SPRIDEN_LAST_NAME,
    SPRIDEN_FIRST_NAME,
    CREDIT_HR_SUM,
    ADMIT_TERM,
-- Two single-column DECODEs joined with ||; RTRIM drops the trailing '; ' so one or both flags read cleanly.
    RTRIM(
        DECODE(SHARED_MATCHES.PIDM, NULL, NULL,
            'RCC MATCH ON SHARED EMAIL - VERIFY; ') ||
        DECODE(STUDENT_EMAIL.EMAIL_ADDRESS, NULL,
            'NO UNCG EMAIL - MANUAL CHECK; '),
        '; ') AS FLAG
FROM GWBMILT
JOIN SPRIDEN
    ON SPRIDEN_PIDM = GWBMILT_PIDM
    AND SPRIDEN_CHANGE_IND IS NULL
LEFT JOIN SFRSTCR_SUM
    ON SFRSTCR_PIDM = GWBMILT_PIDM
LEFT JOIN RECENT_ADMIT
    ON ADMIT_PIDM = GWBMILT_PIDM
LEFT JOIN STUDENT_EMAIL
    ON STUDENT_EMAIL.PIDM = GWBMILT_PIDM
LEFT JOIN SHARED_MATCHES
    ON SHARED_MATCHES.PIDM = GWBMILT_PIDM
-- The benefits indicator comes from the admissions application.
WHERE GWBMILT_MILT_VET_ED_BENF_IND = 'Y'
-- Never certified, in any term.
    AND GWBMILT_PIDM NOT IN
        (SELECT SGRVETN_PIDM
        FROM SGRVETN)
-- Registered now, or admitted for this term or a later one (so an admitted student shows before registering). YYYYTT codes compare correctly as text.
    AND (CREDIT_HR_SUM > 0
        OR ADMIT_TERM >= '&&CURRENT_TERM')
-- Only exclude students whose RCC match was exclusive to them.
-- A shared match keeps the student in the list, flagged for review instead.
    AND GWBMILT_PIDM NOT IN (SELECT PIDM FROM EXCLUSIVE_MATCHES)
ORDER BY ADMIT_TERM DESC, SPRIDEN_LAST_NAME, SPRIDEN_FIRST_NAME;
