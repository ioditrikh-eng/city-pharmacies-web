# Інструкція з розгортання проєкту «Аптеки міста» (Дітріх І.О., гр. 621П)

1. Імпортуйте базу даних у MySQL 8.0 (через MySQL Workbench або консоль):
   `mysql -u root -p < sql/city_pharmacies_full.sql`
   `mysql -u root -p < sql/users_and_grants.sql`

2. Створіть чистий каркас Laravel на сервері:
   `composer create-project laravel/laravel city_pharmacies_app`

3. Скопіюйте файли з папки `laravel_app/` (`routes/`, `app/`, `resources/`) поверх створеного проєкту `city_pharmacies_app/`.

4. Налаштуйте `.env`:
   ```env
   DB_CONNECTION=mysql
   DB_HOST=127.0.0.1
   DB_PORT=3306
   DB_DATABASE=city_pharmacies
   DB_USERNAME=pharm_admin
   DB_PASSWORD=PharmAdmin#2026
   ```

5. Направте веб-сервер (Nginx/Apache) на директорію `city_pharmacies_app/public` або запустіть:
   `php artisan serve --host=0.0.0.0 --port=8000`
