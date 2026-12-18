CREATE USER IF NOT EXISTS 'pharm_admin'@'%' IDENTIFIED BY 'PharmAdmin#2026';
GRANT ALL PRIVILEGES ON city_pharmacies.* TO 'pharm_admin'@'%' WITH GRANT OPTION;

CREATE USER IF NOT EXISTS 'pharm_reader'@'%' IDENTIFIED BY 'PharmRead#2026';
GRANT SELECT ON city_pharmacies.* TO 'pharm_reader'@'%';

CREATE USER IF NOT EXISTS 'pharm_writer'@'%' IDENTIFIED BY 'PharmWrite#2026';
GRANT SELECT, INSERT ON city_pharmacies.* TO 'pharm_writer'@'%';

CREATE USER IF NOT EXISTS 'pharm_operator'@'%' IDENTIFIED BY 'PharmOper#2026';
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON city_pharmacies.* TO 'pharm_operator'@'%';

FLUSH PRIVILEGES;
