SELECT DISTINCT scbcrse_subj_code, 
    scbcrse_crse_numb, 
    scbcrse_csta_code
FROM scbcrse crse
WHERE scbcrse_csta_code <> 'I'
    AND scbcrse_crse_numb NOT IN ('000','1XX','2XX','3XX','4XX','5XX','6XX')
    --AND scbcrse_eff_term still need to exclude new babies
    AND scbcrse_eff_term = (select max(mcrse.scbcrse_eff_term)
                            from scbcrse mcrse
                            where crse.scbcrse_subj_code = mcrse.scbcrse_subj_code
                            and crse.scbcrse_crse_numb = mcrse.scbcrse_crse_numb)
    AND scbcrse_subj_code||scbcrse_crse_numb NOT IN (
        SELECT DISTINCT ssbsect_SUBJ_CODE||ssbsect_CRSE_NUMB
        FROM ssbsect
        WHERE ssbsect_ptrm_end_date > SYSDATE - INTERVAL '5' YEAR)
ORDER BY scbcrse_subj_code, 
    scbcrse_crse_numb;