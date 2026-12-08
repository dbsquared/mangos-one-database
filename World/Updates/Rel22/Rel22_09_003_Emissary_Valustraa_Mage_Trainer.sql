-- ----------------------------------------------------------------
-- Emissary Valustraa (entry 17105) is the draenei mage trainer in
-- the Temple of the Moon, Darnassus. The database only gives her
-- GOSSIP (1) and QUESTGIVER (2) flags, so the trainer option never
-- appears even though her subname reads "Mage Trainer". Class,
-- trainer type and spell template are all unset as well.
--
-- Give her the same trainer setup as the other Alliance class
-- trainers: UNIT_NPC_FLAG_TRAINER (16), TRAINER_TYPE_CLASS (0),
-- class MAGE (8) and the complete mage spell template (71).
-- ----------------------------------------------------------------
DROP PROCEDURE IF EXISTS `update_mangos`;

DELIMITER $$

CREATE PROCEDURE `update_mangos`()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SHOW ERRORS;
        SELECT '* UPDATE FAILED *' AS `===== Status =====`,
               @cCurResult AS `===== DB is on Version: =====`;
        RESIGNAL;
    END;

    SET @cCurVersion := (SELECT `version` FROM `db_version` ORDER BY `version` DESC, `structure` DESC, `content` DESC LIMIT 0,1);
    SET @cCurStructure := (SELECT `structure` FROM `db_version` ORDER BY `version` DESC, `structure` DESC, `content` DESC LIMIT 0,1);
    SET @cCurContent := (SELECT `content` FROM `db_version` ORDER BY `version` DESC, `structure` DESC, `content` DESC LIMIT 0,1);

    SET @cOldVersion = '22';
    SET @cOldStructure = '09';
    SET @cOldContent = '002';

    SET @cNewVersion = '22';
    SET @cNewStructure = '09';
    SET @cNewContent = '003';
    SET @cNewDescription = 'EmissaryValustraaMageTrainer';
    SET @cNewComment = 'Restore mage trainer flags and spell template for Emissary Valustraa (17105)';

    SET @cCurResult := (SELECT `description` FROM `db_version` ORDER BY `version` DESC, `structure` DESC, `content` DESC LIMIT 0,1);
    SET @cOldResult := (SELECT `description` FROM `db_version` WHERE `version` = @cOldVersion AND `structure` = @cOldStructure AND `content` = @cOldContent);
    SET @cNewResult := (SELECT `description` FROM `db_version` WHERE `version` = @cNewVersion AND `structure` = @cNewStructure AND `content` = @cNewContent);

    IF (@cCurResult = @cOldResult) THEN
        START TRANSACTION;

        UPDATE `creature_template`
           SET `NpcFlags` = `NpcFlags` | 16,
               `TrainerType` = 0,
               `TrainerClass` = 8,
               `TrainerTemplateId` = 71
         WHERE `Entry` = 17105;

        IF (SELECT COUNT(*) FROM `creature_template`
             WHERE `Entry` = 17105
               AND (`NpcFlags` & 16) <> 0
               AND `TrainerType` = 0
               AND `TrainerClass` = 8
               AND `TrainerTemplateId` = 71) <> 1 THEN
            SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'Emissary Valustraa trainer configuration validation failed';
        END IF;

        INSERT INTO `db_version` VALUES (@cNewVersion, @cNewStructure,
            @cNewContent, @cNewDescription, @cNewComment);
        SET @cNewResult := (SELECT `description` FROM `db_version`
            WHERE `version` = @cNewVersion AND `structure` = @cNewStructure
              AND `content` = @cNewContent);
        COMMIT;
        SELECT '* UPDATE COMPLETE *' AS `===== Status =====`,
               @cNewResult AS `===== DB is now on Version =====`;
    ELSE
        IF (@cCurResult = @cNewResult) THEN
            SELECT '* UPDATE SKIPPED *' AS `===== Status =====`,
                   @cCurResult AS `===== DB is already on Version =====`;
        ELSEIF (@cCurResult IS NULL) THEN
            SELECT '* UPDATE FAILED *' AS `===== Status =====`,
                   'Unable to locate DB Version Information' AS `============= Error Message =============`;
        ELSE
            SET @cCurOutput = CONCAT(@cCurVersion, '_', @cCurStructure,
                '_', @cCurContent, ' - ', @cCurResult);
            SET @cOldOutput = CONCAT(@cOldVersion, '_', @cOldStructure,
                '_', @cOldContent, ' - ', COALESCE(@cOldResult, 'IS NOT APPLIED'));
            SELECT '* UPDATE SKIPPED *' AS `===== Status =====`,
                   @cOldOutput AS `=== Expected ===`,
                   @cCurOutput AS `===== Found Version =====`;
        END IF;
    END IF;
END $$

DELIMITER ;

CALL update_mangos();
DROP PROCEDURE IF EXISTS `update_mangos`;
