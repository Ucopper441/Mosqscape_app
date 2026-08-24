# Mosqscape admin dashboard

## One-time Supabase setup

1. Open **Supabase Dashboard → SQL Editor**.
2. Run [admin_dashboard_schema.sql](supabase/admin_dashboard_schema.sql).
3. In **Authentication → Users**, create your administrator email and password.
4. In SQL Editor, make that user an administrator:

```sql
insert into public.admins (user_id)
select id from auth.users where email = 'your-admin-email@example.com';
```

## Run the dashboard

From the project root:

```powershell
flutter pub get
flutter run -d chrome -t lib/admin_main.dart
```

Sign in using the admin account. You can then add, edit, publish, or delete mosques, places, food, and events, including uploading images.

The public app now reads published content from the catalogue. Until a category has published content, it keeps using its built-in static content. When you publish a mosque, place, or food item for a category, migrate the remaining items in that category too—published catalogue entries replace the built-in list for that category.
