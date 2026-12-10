--For RCC respondents who are not yet certified for the term, shows their registered credit hours by part of term and level,
--to spot part-of-term problems worth reaching out about before certifying (for example, hours only in a later session).
--Paste RCC respondent emails into RCC_RESPONDENTS below (two parts) before running and edit current term.
--Match is made on email, the only form-validated field. The form requires a UNCG Teams login, so every respondent address is @uncg.edu.
--RCC matching and the shared-address check read active AND inactive TEMA/EMA rows, so a response from an address that has since been deactivated still counts.
--FLAG fires when a student's RCC match came solely from an address shared with another pidm: the response may be the other record owner's.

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

-- Differs from RCC_ROW_MATCHES in rcc-missing.sql: not limited to LAST_CERT, since a respondent may never
-- have been certified before (a first-time VA student). Every pidm/address pair that matched the RCC list,
-- any status (active or inactive), TEMA or EMA.
RCC_ROW_MATCHES AS (
    SELECT G.GOREMAL_PIDM AS PIDM,
        TRIM(LOWER(G.GOREMAL_EMAIL_ADDRESS)) AS EMAIL_ADDR
    FROM GOREMAL G
    JOIN RCC_RESPONDENTS R
        ON R.EMAIL_ADDR = TRIM(LOWER(G.GOREMAL_EMAIL_ADDRESS))
    WHERE G.GOREMAL_EMAL_CODE IN ('TEMA','EMA')),

-- Same as EXCLUSIVE_MATCHES in rcc-missing.sql.
-- Pidms whose RCC match came from an address that is exclusively theirs - a clean match.
EXCLUSIVE_MATCHES AS (
    SELECT DISTINCT RM.PIDM
    FROM RCC_ROW_MATCHES RM
    WHERE NOT EXISTS (
        SELECT 1 FROM SHARED_ADDRESSES SA
        WHERE SA.EMAIL_ADDR = RM.EMAIL_ADDR)),

-- Same as SHARED_MATCHES in rcc-missing.sql.
-- Pidms whose RCC match came from a shared address, kept and flagged for review.
SHARED_MATCHES AS (
    SELECT DISTINCT RM.PIDM
    FROM RCC_ROW_MATCHES RM
    JOIN SHARED_ADDRESSES SA
        ON SA.EMAIL_ADDR = RM.EMAIL_ADDR
    WHERE RM.PIDM NOT IN (SELECT PIDM FROM EXCLUSIVE_MATCHES)),

-- Every respondent pidm, one row each: the two lists above never share a pidm.
-- One row per pidm is what stops a student whose address sits on two GOREMAL rows from having their hours counted twice.
RCC_PIDMS AS (
    SELECT PIDM FROM EXCLUSIVE_MATCHES
    UNION ALL
    SELECT PIDM FROM SHARED_MATCHES)

SELECT
    SPRIDEN_ID,
    SSBSECT_PTRM_CODE,
    SFRSTCR_LEVL_CODE,
    SUM(SFRSTCR_CREDIT_HR) AS TOTAL_CREDIT_HOURS,
-- The same on every row for a student; MAX() only carries it through the GROUP BY.
    MAX(DECODE(SHARED_MATCHES.PIDM, NULL, NULL,
        'RCC MATCH ON SHARED EMAIL - VERIFY')) AS FLAG
FROM SFRSTCR
JOIN SSBSECT
    ON SSBSECT_CRN = SFRSTCR_CRN
    AND SSBSECT_TERM_CODE = SFRSTCR_TERM_CODE
JOIN SPRIDEN
    ON SPRIDEN_PIDM = SFRSTCR_PIDM
    AND SPRIDEN_CHANGE_IND IS NULL
JOIN RCC_PIDMS
    ON RCC_PIDMS.PIDM = SFRSTCR_PIDM
LEFT JOIN SHARED_MATCHES
    ON SHARED_MATCHES.PIDM = SFRSTCR_PIDM
WHERE SFRSTCR_RSTS_CODE IN (
    SELECT STVRSTS_CODE
    FROM STVRSTS
    WHERE STVRSTS_INCL_SECT_ENRL = 'Y')
    AND SFRSTCR_TERM_CODE = '&&CURRENT_TERM'
-- Already certified for the term: nothing left to check.
    AND SFRSTCR_PIDM NOT IN
        (SELECT SGRVETN_PIDM
        FROM SGRVETN
        WHERE SGRVETN_TERM_CODE_VA = '&&CURRENT_TERM')
GROUP BY
    SPRIDEN_ID,
    SSBSECT_PTRM_CODE,
    SFRSTCR_LEVL_CODE
ORDER BY
    SPRIDEN_ID,
    SSBSECT_PTRM_CODE;
