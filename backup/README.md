# Backup & Restore (Data Pump)

Executable backup/restore for requirement 6. The `expdp`/`impdp` commands are
identical on Windows and Linux; only the directory path and script wrapper differ.

Placeholders used below — **change before real use, do not commit real passwords:**

| Setting     | Placeholder | Notes                              |
|-------------|-------------|------------------------------------|
| DB user     | `ums`       | Schema/user created by the project |
| DB password | `ums123`    | Placeholder                        |
| SYS password| `sys123`    | Placeholder, used only for restore |
| Service     | `FREEPDB1`  | Oracle XE 21c: use `XEPDB1`        |

## Run order

1. Create the backup folder and run the one-time setup as SYSDBA:
   - Windows: `mkdir C:\ums_backup`, then `@setup_directory_windows.sql`
   - Linux: `mkdir -p /home/oracle/ums_backup`, then `@setup_directory_linux.sql`
2. Backup: run `backup_windows.bat` or `backup_linux.sh` (`chmod +x backup_linux.sh` first).
3. Restore (destructive — drops schema `ums` first): run `restore_windows.bat` or `restore_linux.sh`.
4. Verify: connect as `ums` and run `@verify.sql`; counts must match the pre-backup numbers.

`expdp`/`impdp` are OS commands and must be run from a terminal on the database
server machine — they cannot be run from SQL*Plus/SQL Developer worksheets.
