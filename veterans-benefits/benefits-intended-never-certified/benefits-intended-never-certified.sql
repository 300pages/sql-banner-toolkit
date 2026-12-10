--Outreach list: students who said on their admissions application that they intend to use VA education benefits,
--have never been VA-certified, and are either registered for the current term or admitted for a later one.
--They may not know they need to request certification.
--Outreach email is the active @uncg.edu TEMA; falls back to an active EMA only if no TEMA exists.
--FLAG fires when no active @uncg.edu outreach address exists; the student is kept, to be reached another way.

-- Edit the term code below before running, then run the whole script with F5 (Run Script), not Ctrl+Enter.
-- SQL Developer substitutes &&CURRENT_TERM as the bare number (checked with SET VERIFY ON), so it is quoted wherever it is compared to a text term column.
DEFINE CURRENT_TERM = '202601'

WITH
-- Differs from SFRSTCR_SUM in rcc-missing.sql: no HAVING, so a student registered for zero hours
-- shows 0 rather than empty. The WHERE below keeps hours > 0 or a later admit term.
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
    GROUP BY GOREMAL_PIDM)

SELECT DISTINCT SPRIDEN_ID,
    STUDENT_EMAIL.EMAIL_ADDRESS,
    SPRIDEN_LAST_NAME,
    SPRIDEN_FIRST_NAME,
    CREDIT_HR_SUM,
    ADMIT_TERM,
    DECODE(STUDENT_EMAIL.EMAIL_ADDRESS, NULL,
        'NO UNCG EMAIL - MANUAL CHECK') AS FLAG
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
-- The benefits indicator comes from the admissions application.
WHERE GWBMILT_MILT_VET_ED_BENF_IND = 'Y'
-- Never certified, in any term.
    AND GWBMILT_PIDM NOT IN
        (SELECT SGRVETN_PIDM
        FROM SGRVETN)
-- Registered now, or admitted for a later term. YYYYTT codes compare correctly as text.
    AND (CREDIT_HR_SUM > 0
        OR ADMIT_TERM > '&&CURRENT_TERM')
ORDER BY ADMIT_TERM DESC, SPRIDEN_LAST_NAME, SPRIDEN_FIRST_NAME;
