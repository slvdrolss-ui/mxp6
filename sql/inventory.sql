CREATE TABLE IF NOT EXISTS `mxp6_inventories` (
    `owner` VARCHAR(80) NOT NULL,
    `data` LONGTEXT NOT NULL,
    PRIMARY KEY (`owner`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
