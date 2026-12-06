-- ----------------------------------------------------------------
-- Webwood Spider Silk (entry 3412) is a quest-only drop from the
-- Webwood spiders in Teldrassil. Without ITEM_FLAG_PARTY_LOOT (0x800)
-- it cannot be picked up by anybody while the group uses master loot:
-- quest-only drops live in Loot::m_questItems, which MasterLoot()
-- never marks as below-threshold, and HandleLootMasterGiveOpcode()
-- only addresses the regular Loot::items array.
--
-- Blizzard flags group-friendly quest items with Flags = 2048 so every
-- party member on the quest receives their own copy regardless of the
-- group's loot method. Apply the same flag here.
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
    SET @cNewDescription = 'WebwoodSilkPartyLoot';
    SET @cNewComment = 'Flag Webwood Spider Silk (3412) as party loot so master loot groups can complete the quest';

    SET @cCurResult := (SELECT `description` FROM `db_version` ORDER BY `version` DESC, `structure` DESC, `content` DESC LIMIT 0,1);
    SET @cOldResult := (SELECT `description` FROM `db_version` WHERE `version` = @cOldVersion AND `structure` = @cOldStructure AND `content` = @cOldContent);
    SET @cNewResult := (SELECT `description` FROM `db_version` WHERE `version` = @cNewVersion AND `structure` = @cNewStructure AND `content` = @cNewContent);

    IF (@cCurResult = @cOldResult) THEN
        START TRANSACTION;

        UPDATE `item_template`
           SET `Flags` = `Flags` | 2048
         WHERE `entry` = 3412
           AND (`Flags` & 2048) = 0;

        IF (SELECT COUNT(*) FROM `item_template`
             WHERE `entry` = 3412 AND (`Flags` & 2048) <> 0) <> 1 THEN
            SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'Webwood Spider Silk party-loot flag validation failed';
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
