SELECT DISTINCT(SPRIDEN_ID)
FROM sprtele
JOIN spriden on spriden_pidm = sprtele_pidm
WHERE     spriden_change_ind is null AND
    '0000000' IN sprtele_phone_number;
