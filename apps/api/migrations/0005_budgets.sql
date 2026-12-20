CREATE TABLE `budgets` (
	`id` text PRIMARY KEY NOT NULL,
	`user_id` text NOT NULL,
	`category_id` text NOT NULL,
	`currency` text NOT NULL,
	`month` text NOT NULL,
	`limit_minor` integer NOT NULL,
	`updated_at` integer,
	`created_at` integer DEFAULT (unixepoch('subsec') * 1000) NOT NULL,
	FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON UPDATE no action ON DELETE no action,
	FOREIGN KEY (`category_id`) REFERENCES `categories`(`id`) ON UPDATE no action ON DELETE no action,
	CONSTRAINT "budgets_limit_positive" CHECK("budgets"."limit_minor" > 0)
);
--> statement-breakpoint
CREATE UNIQUE INDEX `budgets_user_cat_cur_month_idx` ON `budgets` (`user_id`,`category_id`,`currency`,`month`);--> statement-breakpoint
CREATE INDEX `budgets_user_month_idx` ON `budgets` (`user_id`,`month`);