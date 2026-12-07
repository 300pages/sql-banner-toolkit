SELECT
    spriden_id,
    ssbsect_ptrm_code,
    SFRSTCR_LEVL_CODE,
    SUM(sfrstcr_credit_hr) AS total_credit_hours
FROM sfrstcr
JOIN ssbsect
    ON ssbsect_crn = sfrstcr_crn
   AND ssbsect_term_code = sfrstcr_term_code
LEFT JOIN SPRIDEN
    ON SPRIDEN_PIDM=sfrstcr_PIDM
LEFT JOIN GOREMAL
    ON GOREMAL_PIDM=SPRIDEN_PIDM
    
WHERE sfrstcr_rsts_code IN (
    SELECT stvrsts_code
    FROM stvrsts
    WHERE stvrsts_incl_sect_enrl = 'Y')
    AND sfrstcr_term_code = '202601'
    AND SPRIDEN_CHANGE_IND IS NULL
    AND GOREMAL_EMAL_CODE='TEMA'
    AND sfrstcr_PIDM NOT IN 
    (SELECT SGRVETN_PIDM
            FROM SGRVETN
            WHERE SGRVETN_TERM_CODE_VA='202601')
    AND LOWER(GOREMAL_EMAIL_ADDRESS) IN ('student@uncg.edu')
GROUP BY
    spriden_id,
    ssbsect_ptrm_code,
    SFRSTCR_LEVL_CODE
ORDER BY
    spriden_id,
    ssbsect_ptrm_code;

