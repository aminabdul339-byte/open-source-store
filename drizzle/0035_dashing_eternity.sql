ALTER TABLE `user` ADD `closed_at` integer;--> statement-breakpoint
ALTER TABLE `email_change_codes` ADD `purpose` text DEFAULT 'email_change' NOT NULL;