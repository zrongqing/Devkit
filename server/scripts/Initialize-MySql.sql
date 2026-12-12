-- Apply once to an empty MySQL 8.4 database using utf8mb4/utf8mb4_0900_as_ci.

CREATE TABLE `sys_administration_event` (
    `id` bigint NOT NULL AUTO_INCREMENT,
    `occurred_utc` datetime(6) NOT NULL,
    `actor_id` char(36) NOT NULL,
    `operation` varchar(512) NOT NULL,
    `trace_id` varchar(128) NOT NULL,
    PRIMARY KEY (`id`)
);


CREATE TABLE `sys_department` (
    `id` char(36) NOT NULL,
    `name` varchar(100) NOT NULL,
    `parent_id` char(36) NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_sys_department_sys_department_parent_id` FOREIGN KEY (`parent_id`) REFERENCES `sys_department` (`id`) ON DELETE RESTRICT
);


CREATE TABLE `sys_menu` (
    `id` char(36) NOT NULL,
    `menu_code` varchar(120) NOT NULL,
    `type` varchar(20) NOT NULL,
    `parent_code` varchar(120) NULL,
    `title` varchar(120) NOT NULL,
    `route_key` varchar(120) NULL,
    `icon_key` varchar(80) NULL,
    `order` int NOT NULL,
    `enabled` tinyint(1) NOT NULL,
    `is_public` tinyint(1) NOT NULL,
    `is_closable` tinyint(1) NOT NULL,
    `source` varchar(20) NOT NULL,
    `required_permissions_json` longtext NOT NULL,
    `declaration_json` longtext NULL,
    `revision` int NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `ak_sys_menu_menu_code` UNIQUE (`menu_code`),
    CONSTRAINT `fk_sys_menu_sys_menu_parent_code` FOREIGN KEY (`parent_code`) REFERENCES `sys_menu` (`menu_code`) ON DELETE RESTRICT
);


CREATE TABLE `sys_menu_state` (
    `id` int NOT NULL,
    `version` int NOT NULL,
    PRIMARY KEY (`id`)
);


CREATE TABLE `sys_role` (
    `id` char(36) NOT NULL,
    `name` varchar(100) NOT NULL,
    `normalized_name` varchar(100) NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    PRIMARY KEY (`id`)
);


CREATE TABLE `sys_system_settings` (
    `id` int NOT NULL,
    `time_zone` varchar(128) NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `ck_sys_system_settings_singleton` CHECK (id = 1)
);


CREATE TABLE `sys_user` (
    `id` char(36) NOT NULL,
    `user_name` varchar(100) NOT NULL,
    `normalized_user_name` varchar(100) NOT NULL,
    `email` varchar(320) NOT NULL,
    `normalized_email` varchar(320) NOT NULL,
    `password_hash` varchar(1000) NOT NULL,
    `failed_access_count` int NOT NULL,
    `lockout_end_utc` datetime(6) NULL,
    `authentication_version` int NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    PRIMARY KEY (`id`)
);


CREATE TABLE `sys_position` (
    `id` char(36) NOT NULL,
    `department_id` char(36) NOT NULL,
    `name` varchar(100) NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_sys_position_sys_department_department_id` FOREIGN KEY (`department_id`) REFERENCES `sys_department` (`id`) ON DELETE RESTRICT
);


CREATE TABLE `sys_role_claim` (
    `id` char(36) NOT NULL,
    `role_id` char(36) NOT NULL,
    `claim_type` varchar(256) NOT NULL,
    `claim_value` longtext NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_sys_role_claim_sys_role_role_id` FOREIGN KEY (`role_id`) REFERENCES `sys_role` (`id`) ON DELETE RESTRICT
);


CREATE TABLE `sys_refresh_token` (
    `id` char(36) NOT NULL,
    `user_id` char(36) NOT NULL,
    `token_hash` varchar(64) NOT NULL,
    `expires_at_utc` datetime(6) NOT NULL,
    `revoked_at_utc` datetime(6) NULL,
    `replaced_by_token_hash` varchar(64) NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_sys_refresh_token_sys_user_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE RESTRICT
);


CREATE TABLE `sys_user_claim` (
    `id` char(36) NOT NULL,
    `user_id` char(36) NOT NULL,
    `claim_type` varchar(256) NOT NULL,
    `claim_value` longtext NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_sys_user_claim_sys_user_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE RESTRICT
);


CREATE TABLE `sys_user_login` (
    `id` char(36) NOT NULL,
    `user_id` char(36) NOT NULL,
    `login_provider` varchar(128) NOT NULL,
    `provider_key` varchar(128) NOT NULL,
    `provider_display_name` varchar(256) NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_sys_user_login_sys_user_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE RESTRICT
);


CREATE TABLE `sys_user_role` (
    `id` char(36) NOT NULL,
    `user_id` char(36) NOT NULL,
    `role_id` char(36) NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_sys_user_role_sys_role_role_id` FOREIGN KEY (`role_id`) REFERENCES `sys_role` (`id`) ON DELETE RESTRICT,
    CONSTRAINT `fk_sys_user_role_sys_user_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE RESTRICT
);


CREATE TABLE `sys_user_token` (
    `id` char(36) NOT NULL,
    `user_id` char(36) NOT NULL,
    `login_provider` varchar(128) NOT NULL,
    `name` varchar(128) NOT NULL,
    `value` longtext NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_sys_user_token_sys_user_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE RESTRICT
);


CREATE TABLE `sys_occupancy` (
    `user_id` char(36) NOT NULL,
    `position_id` char(36) NOT NULL,
    PRIMARY KEY (`position_id`, `user_id`),
    CONSTRAINT `fk_sys_occupancy_sys_position_position_id` FOREIGN KEY (`position_id`) REFERENCES `sys_position` (`id`) ON DELETE RESTRICT,
    CONSTRAINT `fk_sys_occupancy_sys_user_user_id` FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`) ON DELETE RESTRICT
);


INSERT INTO `sys_menu_state` (`id`, `version`)
VALUES (1, 0);
SELECT ROW_COUNT();



INSERT INTO `sys_system_settings` (`id`, `time_zone`)
VALUES (1, NULL);
SELECT ROW_COUNT();



CREATE UNIQUE INDEX `ix_sys_department_parent_id_name` ON `sys_department` (`parent_id`, `name`);


CREATE INDEX `ix_sys_menu_parent_code` ON `sys_menu` (`parent_code`);


CREATE INDEX `ix_sys_occupancy_user_id` ON `sys_occupancy` (`user_id`);


CREATE UNIQUE INDEX `ix_sys_position_department_id_name` ON `sys_position` (`department_id`, `name`);


CREATE UNIQUE INDEX `ix_sys_refresh_token_token_hash` ON `sys_refresh_token` (`token_hash`);


CREATE INDEX `ix_sys_refresh_token_user_id_expires_at_utc` ON `sys_refresh_token` (`user_id`, `expires_at_utc`);


CREATE UNIQUE INDEX `ix_sys_role_normalized_name` ON `sys_role` (`normalized_name`);


CREATE INDEX `ix_sys_role_claim_role_id` ON `sys_role_claim` (`role_id`);


CREATE UNIQUE INDEX `ix_sys_user_normalized_email` ON `sys_user` (`normalized_email`);


CREATE UNIQUE INDEX `ix_sys_user_normalized_user_name` ON `sys_user` (`normalized_user_name`);


CREATE INDEX `ix_sys_user_claim_user_id` ON `sys_user_claim` (`user_id`);


CREATE UNIQUE INDEX `ix_sys_user_login_login_provider_provider_key` ON `sys_user_login` (`login_provider`, `provider_key`);


CREATE INDEX `ix_sys_user_login_user_id` ON `sys_user_login` (`user_id`);


CREATE INDEX `ix_sys_user_role_role_id` ON `sys_user_role` (`role_id`);


CREATE UNIQUE INDEX `ix_sys_user_role_user_id_role_id` ON `sys_user_role` (`user_id`, `role_id`);


CREATE UNIQUE INDEX `ix_sys_user_token_user_id_login_provider_name` ON `sys_user_token` (`user_id`, `login_provider`, `name`);



CREATE TABLE `file_migration_item` (
    `id` char(36) NOT NULL,
    `job_id` char(36) NOT NULL,
    `file_id` char(36) NOT NULL,
    `source_location_id` char(36) NOT NULL,
    `target_location_id` char(36) NOT NULL,
    `status` longtext NOT NULL,
    `error` longtext NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    PRIMARY KEY (`id`)
);


CREATE TABLE `file_storage_job` (
    `id` char(36) NOT NULL,
    `kind` longtext NOT NULL,
    `target_id` char(36) NOT NULL,
    `payload_json` longtext NOT NULL,
    `status` varchar(30) NOT NULL,
    `progress` int NOT NULL,
    `attempts` int NOT NULL,
    `error` longtext NOT NULL,
    `lease_until_utc` datetime(6) NULL,
    `lease_id` char(36) NULL,
    `retry_after_utc` datetime(6) NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    `owner_id` char(36) NOT NULL,
    `revision` int NOT NULL,
    PRIMARY KEY (`id`)
);


CREATE TABLE `file_storage_location` (
    `id` char(36) NOT NULL,
    `name` longtext NOT NULL,
    `root_path` varchar(1000) NOT NULL,
    `writable` tinyint(1) NOT NULL,
    `live_writable` int AS (CASE WHEN writable = 1 AND is_deleted = 0 THEN 1 END) NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    PRIMARY KEY (`id`)
);


CREATE TABLE `file_stored_file` (
    `id` char(36) NOT NULL,
    `name` varchar(300) NOT NULL,
    `content_type` longtext NOT NULL,
    `purpose` longtext NOT NULL,
    `object_key` varchar(200) NOT NULL,
    `length` bigint NOT NULL,
    `sha256` longtext NOT NULL,
    `location_id` char(36) NOT NULL,
    `status` varchar(30) NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    `owner_id` char(36) NOT NULL,
    `revision` int NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_file_stored_file_file_storage_location_location_id` FOREIGN KEY (`location_id`) REFERENCES `file_storage_location` (`id`) ON DELETE RESTRICT
);


CREATE TABLE `file_reference` (
    `id` char(36) NOT NULL,
    `owner_id` char(36) NOT NULL,
    `file_id` char(36) NOT NULL,
    `module` varchar(450) NOT NULL,
    `entity_id` char(36) NOT NULL,
    `live_reference` int AS (CASE WHEN is_deleted = 0 THEN 1 END) NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_file_reference_file_stored_file_file_id` FOREIGN KEY (`file_id`) REFERENCES `file_stored_file` (`id`) ON DELETE RESTRICT
);


CREATE UNIQUE INDEX `ix_file_migration_item_job_id_file_id` ON `file_migration_item` (`job_id`, `file_id`);


CREATE UNIQUE INDEX `ix_file_reference_file_id_entity_id_module_live_reference` ON `file_reference` (`file_id`, `entity_id`, `module`, `live_reference`);


CREATE INDEX `ix_file_storage_job_owner_id` ON `file_storage_job` (`owner_id`);


CREATE INDEX `ix_file_storage_job_status_lease_until_utc` ON `file_storage_job` (`status`, `lease_until_utc`);


CREATE UNIQUE INDEX `ix_file_storage_location_live_writable` ON `file_storage_location` (`live_writable`);


CREATE INDEX `ix_file_stored_file_location_id_status` ON `file_stored_file` (`location_id`, `status`);


CREATE INDEX `ix_file_stored_file_owner_id` ON `file_stored_file` (`owner_id`);



CREATE TABLE `module_buffered_command` (
    `id` char(36) NOT NULL,
    `source_module` varchar(100) NOT NULL,
    `target_module` varchar(100) NOT NULL,
    `sequence` bigint NOT NULL,
    `command_type` varchar(200) NOT NULL,
    `schema_version` int NOT NULL,
    `payload` longtext NOT NULL,
    `idempotency_key` varchar(200) NOT NULL,
    `correlation_id` varchar(100) NULL,
    `status` int NOT NULL,
    `delivery_attempts` int NOT NULL,
    `available_at_utc` datetime(6) NOT NULL,
    `lease_id` char(36) NULL,
    `leased_by_instance_id` varchar(100) NULL,
    `lease_expires_at_utc` datetime(6) NULL,
    `completed_at_utc` datetime(6) NULL,
    `last_error` varchar(2000) NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    PRIMARY KEY (`id`)
);


CREATE TABLE `module_command_sequence` (
    `id` char(36) NOT NULL,
    `target_module` varchar(100) NOT NULL,
    `next_value` bigint NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    PRIMARY KEY (`id`)
);


CREATE TABLE `module_instance` (
    `id` char(36) NOT NULL,
    `module_key` varchar(100) NOT NULL,
    `instance_id` varchar(100) NOT NULL,
    `version` varchar(50) NOT NULL,
    `base_address` varchar(2048) NOT NULL,
    `state` int NOT NULL,
    `started_at_utc` datetime(6) NOT NULL,
    `last_heartbeat_at_utc` datetime(6) NOT NULL,
    `stopped_at_utc` datetime(6) NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    PRIMARY KEY (`id`)
);


CREATE TABLE `study_knowledge_base` (
    `id` char(36) NOT NULL,
    `name` varchar(200) NOT NULL,
    `description` longtext NOT NULL,
    `tags` longtext NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    `owner_id` char(36) NOT NULL,
    `revision` int NOT NULL,
    PRIMARY KEY (`id`)
);


CREATE TABLE `study_mistake` (
    `id` char(36) NOT NULL,
    `project_id` char(36) NOT NULL,
    `question_id` char(36) NOT NULL,
    `wrong_count` int NOT NULL,
    `answer_count` int NOT NULL,
    `mastered` tinyint(1) NOT NULL,
    `last_answered_at_utc` datetime(6) NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    `owner_id` char(36) NOT NULL,
    `revision` int NOT NULL,
    PRIMARY KEY (`id`)
);


CREATE TABLE `study_project` (
    `id` char(36) NOT NULL,
    `name` varchar(200) NOT NULL,
    `description` longtext NOT NULL,
    `target_date` datetime(6) NULL,
    `knowledge_base_ids_json` longtext NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    `owner_id` char(36) NOT NULL,
    `revision` int NOT NULL,
    PRIMARY KEY (`id`)
);


CREATE TABLE `study_query_history` (
    `id` char(36) NOT NULL,
    `project_id` char(36) NOT NULL,
    `query` longtext NOT NULL,
    `answer` longtext NOT NULL,
    `citations_json` longtext NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    `owner_id` char(36) NOT NULL,
    `revision` int NOT NULL,
    PRIMARY KEY (`id`)
);


CREATE TABLE `workspace_file_release_outbox` (
    `id` char(36) NOT NULL,
    `entity_id` char(36) NOT NULL,
    `keep_if_version_exists` tinyint(1) NOT NULL,
    `not_before_utc` datetime(6) NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    PRIMARY KEY (`id`)
);


CREATE TABLE `workspace_job` (
    `id` char(36) NOT NULL,
    `kind` longtext NOT NULL,
    `target_id` char(36) NOT NULL,
    `payload_json` longtext NOT NULL,
    `status` varchar(30) NOT NULL,
    `progress` int NOT NULL,
    `attempts` int NOT NULL,
    `error` longtext NOT NULL,
    `lease_until_utc` datetime(6) NULL,
    `lease_id` char(36) NULL,
    `retry_after_utc` datetime(6) NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    `owner_id` char(36) NOT NULL,
    `revision` int NOT NULL,
    PRIMARY KEY (`id`)
);


CREATE TABLE `study_question` (
    `id` char(36) NOT NULL,
    `generation_job_id` char(36) NULL,
    `generation_ordinal` int NOT NULL,
    `knowledge_base_id` char(36) NOT NULL,
    `type` longtext NOT NULL,
    `stem` longtext NOT NULL,
    `options_json` longtext NOT NULL,
    `answers_json` longtext NOT NULL,
    `explanation` longtext NOT NULL,
    `citations_json` longtext NOT NULL,
    `tags` longtext NOT NULL,
    `difficulty` longtext NOT NULL,
    `status` varchar(30) NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    `owner_id` char(36) NOT NULL,
    `revision` int NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_study_question_study_knowledge_base_knowledge_base_id` FOREIGN KEY (`knowledge_base_id`) REFERENCES `study_knowledge_base` (`id`) ON DELETE RESTRICT
);


CREATE TABLE `study_source` (
    `id` char(36) NOT NULL,
    `knowledge_base_id` char(36) NOT NULL,
    `title` varchar(300) NOT NULL,
    `file_id` char(36) NULL,
    `kind` longtext NOT NULL,
    `text` longtext NOT NULL,
    `status` longtext NOT NULL,
    `warning` longtext NOT NULL,
    `published_revision` int NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    `owner_id` char(36) NOT NULL,
    `revision` int NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_study_source_study_knowledge_base_knowledge_base_id` FOREIGN KEY (`knowledge_base_id`) REFERENCES `study_knowledge_base` (`id`) ON DELETE RESTRICT
);


CREATE TABLE `study_attempt` (
    `id` char(36) NOT NULL,
    `project_id` char(36) NOT NULL,
    `mode` longtext NOT NULL,
    `status` varchar(30) NOT NULL,
    `deadline_utc` datetime(6) NULL,
    `submitted_at_utc` datetime(6) NULL,
    `questions_json` longtext NOT NULL,
    `answers_json` longtext NOT NULL,
    `score` decimal(6,2) NULL,
    `pass_score` int NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    `owner_id` char(36) NOT NULL,
    `revision` int NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_study_attempt_study_project_project_id` FOREIGN KEY (`project_id`) REFERENCES `study_project` (`id`) ON DELETE RESTRICT
);


CREATE TABLE `study_source_version` (
    `id` char(36) NOT NULL,
    `source_id` char(36) NOT NULL,
    `file_id` char(36) NULL,
    `title` longtext NOT NULL,
    `text` longtext NOT NULL,
    `blocks_json` longtext NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    `owner_id` char(36) NOT NULL,
    `revision` int NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_study_source_version_study_source_source_id` FOREIGN KEY (`source_id`) REFERENCES `study_source` (`id`) ON DELETE RESTRICT
);


CREATE TABLE `study_chunk` (
    `id` char(36) NOT NULL,
    `knowledge_base_id` char(36) NOT NULL,
    `source_id` char(36) NOT NULL,
    `version_id` char(36) NOT NULL,
    `ordinal` int NOT NULL,
    `page` int NULL,
    `location` longtext NOT NULL,
    `text` longtext NOT NULL,
    `heading` longtext NOT NULL,
    `embedding_profile` longtext NOT NULL,
    `created_by` char(36) NULL,
    `updated_by` char(36) NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    `is_deleted` tinyint(1) NOT NULL,
    `owner_id` char(36) NOT NULL,
    `revision` int NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_study_chunk_study_source_version_version_id` FOREIGN KEY (`version_id`) REFERENCES `study_source_version` (`id`) ON DELETE RESTRICT
);


CREATE TABLE `sys_code_counter` (
    `rule_id` char(36) NOT NULL,
    `period_key` varchar(8) COLLATE utf8mb4_0900_bin NOT NULL,
    `last_value` bigint NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    PRIMARY KEY (`rule_id`, `period_key`),
    CONSTRAINT `ck_sys_code_counter_value` CHECK (`last_value` BETWEEN 1 AND 999999999999)
);


CREATE TABLE `sys_code_event` (
    `id` char(36) NOT NULL,
    `rule_id` char(36) NOT NULL,
    `action` varchar(16) NOT NULL,
    `revision` bigint NOT NULL,
    `version_no` int NULL,
    `actor_id` char(36) NOT NULL,
    `occurred_at_utc` datetime(6) NOT NULL,
    `reason` varchar(256) NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `ck_sys_code_event_action` CHECK (action IN ('create','save_draft','publish','disable','enable'))
);


CREATE TABLE `sys_code_issue` (
    `id` char(36) NOT NULL,
    `rule_id` char(36) NOT NULL,
    `version_no` int NOT NULL,
    `period_key` varchar(8) COLLATE utf8mb4_0900_bin NOT NULL,
    `sequence_value` bigint NOT NULL,
    `code` varchar(64) COLLATE utf8mb4_0900_bin NOT NULL,
    `request_id` char(36) NOT NULL,
    `business_id` char(36) NOT NULL,
    `issued_by` char(36) NOT NULL,
    `issued_at_utc` datetime(6) NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `ck_sys_code_issue_value` CHECK (sequence_value BETWEEN 1 AND 999999999999),
    CONSTRAINT `fk_sys_code_issue_sys_code_counter_rule_id_period_key` FOREIGN KEY (`rule_id`, `period_key`) REFERENCES `sys_code_counter` (`rule_id`, `period_key`) ON DELETE RESTRICT
);


CREATE TABLE `sys_code_rule` (
    `id` char(36) NOT NULL,
    `rule_key` varchar(64) COLLATE utf8mb4_0900_bin NOT NULL,
    `module_key` varchar(64) COLLATE utf8mb4_0900_bin NOT NULL,
    `name` varchar(100) NOT NULL,
    `status` varchar(16) NOT NULL,
    `active_version_no` int NULL,
    `draft_json` longtext NULL,
    `revision` bigint NOT NULL,
    `created_by` char(36) NOT NULL,
    `updated_by` char(36) NOT NULL,
    `created_at_utc` datetime(6) NOT NULL,
    `updated_at_utc` datetime(6) NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `ck_sys_code_rule_draft` CHECK (draft_json IS NULL OR JSON_VALID(draft_json) = 1),
    CONSTRAINT `ck_sys_code_rule_revision` CHECK (revision >= 1),
    CONSTRAINT `ck_sys_code_rule_status` CHECK ((status = 'unpublished' AND active_version_no IS NULL) OR (status IN ('enabled','disabled') AND active_version_no IS NOT NULL))
);


CREATE TABLE `sys_code_version` (
    `rule_id` char(36) NOT NULL,
    `version_no` int NOT NULL,
    `definition_json` longtext NOT NULL,
    `reason` varchar(256) NOT NULL,
    `published_by` char(36) NOT NULL,
    `published_at_utc` datetime(6) NOT NULL,
    PRIMARY KEY (`rule_id`, `version_no`),
    CONSTRAINT `ck_sys_code_version_definition` CHECK (JSON_VALID(definition_json) = 1),
    CONSTRAINT `ck_sys_code_version_number` CHECK (version_no >= 1),
    CONSTRAINT `fk_sys_code_version_sys_code_rule_rule_id` FOREIGN KEY (`rule_id`) REFERENCES `sys_code_rule` (`id`) ON DELETE RESTRICT
);


CREATE UNIQUE INDEX `ix_module_buffered_command_modules_idempotency_key` ON `module_buffered_command` (`source_module`, `target_module`, `idempotency_key`);


CREATE UNIQUE INDEX `ix_module_buffered_command_target_module_sequence` ON `module_buffered_command` (`target_module`, `sequence`);


CREATE INDEX `ix_module_buffered_command_target_module_status_sequence` ON `module_buffered_command` (`target_module`, `status`, `sequence`);


CREATE UNIQUE INDEX `ix_module_command_sequence_target_module` ON `module_command_sequence` (`target_module`);


CREATE UNIQUE INDEX `ix_module_instance_module_key_instance_id` ON `module_instance` (`module_key`, `instance_id`);


CREATE INDEX `ix_module_instance_module_key_last_heartbeat_at_utc` ON `module_instance` (`module_key`, `last_heartbeat_at_utc`);


CREATE INDEX `ix_study_attempt_owner_id` ON `study_attempt` (`owner_id`);


CREATE INDEX `ix_study_attempt_project_id` ON `study_attempt` (`project_id`);


CREATE INDEX `ix_study_attempt_status_deadline_utc` ON `study_attempt` (`status`, `deadline_utc`);


CREATE INDEX `ix_study_chunk_knowledge_base_id_source_id_revision` ON `study_chunk` (`knowledge_base_id`, `source_id`, `revision`);


CREATE INDEX `ix_study_chunk_owner_id` ON `study_chunk` (`owner_id`);


CREATE INDEX `ix_study_chunk_version_id` ON `study_chunk` (`version_id`);


CREATE INDEX `ix_study_knowledge_base_owner_id` ON `study_knowledge_base` (`owner_id`);


CREATE INDEX `ix_study_mistake_owner_id` ON `study_mistake` (`owner_id`);


CREATE UNIQUE INDEX `ix_study_mistake_owner_id_project_id_question_id` ON `study_mistake` (`owner_id`, `project_id`, `question_id`);


CREATE INDEX `ix_study_project_owner_id` ON `study_project` (`owner_id`);


CREATE INDEX `ix_study_query_history_owner_id` ON `study_query_history` (`owner_id`);


CREATE INDEX `ix_study_query_history_project_id` ON `study_query_history` (`project_id`);


CREATE INDEX `ix_study_question_knowledge_base_id_status` ON `study_question` (`knowledge_base_id`, `status`);


CREATE INDEX `ix_study_question_owner_id` ON `study_question` (`owner_id`);


CREATE INDEX `ix_study_source_knowledge_base_id` ON `study_source` (`knowledge_base_id`);


CREATE INDEX `ix_study_source_owner_id` ON `study_source` (`owner_id`);


CREATE INDEX `ix_study_source_version_owner_id` ON `study_source_version` (`owner_id`);


CREATE UNIQUE INDEX `ix_study_source_version_source_id_revision` ON `study_source_version` (`source_id`, `revision`);


CREATE INDEX `ix_sys_code_event_rule_id_occurred_at_utc_id` ON `sys_code_event` (`rule_id`, `occurred_at_utc`, `id`);


CREATE UNIQUE INDEX `ix_sys_code_event_rule_id_revision` ON `sys_code_event` (`rule_id`, `revision`);


CREATE INDEX `ix_sys_code_event_rule_id_version_no` ON `sys_code_event` (`rule_id`, `version_no`);


CREATE UNIQUE INDEX `ix_sys_code_issue_rule_id_business_id` ON `sys_code_issue` (`rule_id`, `business_id`);


CREATE UNIQUE INDEX `ix_sys_code_issue_rule_id_code` ON `sys_code_issue` (`rule_id`, `code`);


CREATE INDEX `ix_sys_code_issue_rule_id_issued_at_utc_id` ON `sys_code_issue` (`rule_id`, `issued_at_utc`, `id`);


CREATE UNIQUE INDEX `ix_sys_code_issue_rule_id_period_key_sequence_value` ON `sys_code_issue` (`rule_id`, `period_key`, `sequence_value`);


CREATE UNIQUE INDEX `ix_sys_code_issue_rule_id_request_id` ON `sys_code_issue` (`rule_id`, `request_id`);


CREATE INDEX `ix_sys_code_issue_rule_id_version_no` ON `sys_code_issue` (`rule_id`, `version_no`);


CREATE INDEX `ix_sys_code_rule_id_active_version_no` ON `sys_code_rule` (`id`, `active_version_no`);


CREATE INDEX `ix_sys_code_rule_module_key_status_updated_at_utc_id` ON `sys_code_rule` (`module_key`, `status`, `updated_at_utc`, `id`);


CREATE UNIQUE INDEX `ix_sys_code_rule_rule_key` ON `sys_code_rule` (`rule_key`);


CREATE INDEX `ix_workspace_file_release_outbox_entity_version` ON `workspace_file_release_outbox` (`entity_id`, `keep_if_version_exists`);


CREATE INDEX `ix_workspace_file_release_outbox_not_before_utc` ON `workspace_file_release_outbox` (`not_before_utc`);


CREATE INDEX `ix_workspace_job_owner_id` ON `workspace_job` (`owner_id`);


CREATE INDEX `ix_workspace_job_status_lease_until_utc` ON `workspace_job` (`status`, `lease_until_utc`);


ALTER TABLE `sys_code_counter` ADD CONSTRAINT `fk_sys_code_counter_sys_code_rule_rule_id` FOREIGN KEY (`rule_id`) REFERENCES `sys_code_rule` (`id`) ON DELETE RESTRICT;


ALTER TABLE `sys_code_event` ADD CONSTRAINT `fk_sys_code_event_sys_code_rule_rule_id` FOREIGN KEY (`rule_id`) REFERENCES `sys_code_rule` (`id`) ON DELETE RESTRICT;


ALTER TABLE `sys_code_event` ADD CONSTRAINT `fk_sys_code_event_sys_code_version_rule_id_version_no` FOREIGN KEY (`rule_id`, `version_no`) REFERENCES `sys_code_version` (`rule_id`, `version_no`) ON DELETE RESTRICT;


ALTER TABLE `sys_code_issue` ADD CONSTRAINT `fk_sys_code_issue_sys_code_version_rule_id_version_no` FOREIGN KEY (`rule_id`, `version_no`) REFERENCES `sys_code_version` (`rule_id`, `version_no`) ON DELETE RESTRICT;


ALTER TABLE `sys_code_rule` ADD CONSTRAINT `fk_sys_code_rule_sys_code_version_id_active_version_no` FOREIGN KEY (`id`, `active_version_no`) REFERENCES `sys_code_version` (`rule_id`, `version_no`) ON DELETE RESTRICT;


