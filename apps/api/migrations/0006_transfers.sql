CREATE TABLE `transfers` (
	`id` text PRIMARY KEY NOT NULL,
	`user_id` text NOT NULL,
	`from_wallet_id` text NOT NULL,
	`to_wallet_id` text NOT NULL,
	`amount_minor` integer NOT NULL,
	`currency` text NOT NULL,
	`note` text,
	`occurred_at` integer NOT NULL,
	`local_date` text NOT NULL,
	`client_id` text,
	`draft_id` text,
	`deleted_at` integer,
	`created_at` integer DEFAULT (unixepoch('subsec') * 1000) NOT NULL,
	FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON UPDATE no action ON DELETE no action,
	FOREIGN KEY (`from_wallet_id`) REFERENCES `wallets`(`id`) ON UPDATE no action ON DELETE no action,
	FOREIGN KEY (`to_wallet_id`) REFERENCES `wallets`(`id`) ON UPDATE no action ON DELETE no action,
	FOREIGN KEY (`draft_id`) REFERENCES `assistant_drafts`(`id`) ON UPDATE no action ON DELETE no action,
	CONSTRAINT "transfers_amount_positive" CHECK("transfers"."amount_minor" > 0),
	CONSTRAINT "transfers_distinct_wallets" CHECK("transfers"."from_wallet_id" <> "transfers"."to_wallet_id")
);
--> statement-breakpoint
CREATE UNIQUE INDEX `transfers_user_client_idx` ON `transfers` (`user_id`,`client_id`);--> statement-breakpoint
CREATE INDEX `transfers_user_occurred_idx` ON `transfers` (`user_id`,`occurred_at`);--> statement-breakpoint
ALTER TABLE `assistant_drafts` ADD `kind` text DEFAULT 'transactions' NOT NULL;--> statement-breakpoint
ALTER TABLE `transactions` ADD `transfer_id` text REFERENCES transfers(id);--> statement-breakpoint
CREATE INDEX `transactions_transfer_idx` ON `transactions` (`transfer_id`);