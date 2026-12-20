ALTER TABLE `transactions` ADD `client_id` text;--> statement-breakpoint
ALTER TABLE `transactions` ADD `updated_at` integer;--> statement-breakpoint
CREATE INDEX `transactions_user_occurred_idx` ON `transactions` (`user_id`,`occurred_at`);--> statement-breakpoint
CREATE UNIQUE INDEX `transactions_user_client_idx` ON `transactions` (`user_id`,`client_id`);