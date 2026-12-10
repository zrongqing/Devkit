-- Execute against the Application service's configured SQL Server database.
-- Safe to repeat: existing settings are preserved.
SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF OBJECT_ID(N'dbo.sys_system_settings', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.sys_system_settings
    (
        id int NOT NULL,
        time_zone nvarchar(128) NULL,
        CONSTRAINT pk_sys_system_settings PRIMARY KEY (id),
        CONSTRAINT ck_sys_system_settings_singleton CHECK (id = 1)
    );
END;

IF NOT EXISTS (SELECT 1 FROM dbo.sys_system_settings WITH (UPDLOCK, HOLDLOCK) WHERE id = 1)
BEGIN
    INSERT INTO dbo.sys_system_settings (id, time_zone) VALUES (1, NULL);
END;

COMMIT TRANSACTION;

SELECT id, time_zone FROM dbo.sys_system_settings WHERE id = 1;
