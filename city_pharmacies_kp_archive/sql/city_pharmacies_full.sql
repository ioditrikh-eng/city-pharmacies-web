-- ============================================================================
-- Курсовий проєкт з дисципліни «Реляційні бази даних (КР)»
-- Тема: «Аптеки міста» (Варіант КП 1)
-- Виконав: студент 3 курсу гр. 621П Дітріх І.О.
-- Перевірив: ас. каф. 603 Носиков О.С.
-- ============================================================================

DROP DATABASE IF EXISTS city_pharmacies;
CREATE DATABASE city_pharmacies CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE city_pharmacies;

-- 1. Довідники та основні таблиці
CREATE TABLE pharmacies (
    pharmacy_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    address VARCHAR(255) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB;

CREATE TABLE categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description VARCHAR(255) DEFAULT NULL,
    markup_percent DECIMAL(5,2) NOT NULL DEFAULT 15.00
) ENGINE=InnoDB;

CREATE TABLE manufacturers (
    manufacturer_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    country VARCHAR(80) DEFAULT NULL,
    phone VARCHAR(20) DEFAULT NULL,
    markup_percent DECIMAL(5,2) NOT NULL DEFAULT 10.00
) ENGINE=InnoDB;

CREATE TABLE suppliers (
    supplier_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    address VARCHAR(255) NOT NULL,
    phone VARCHAR(20) DEFAULT NULL,
    email VARCHAR(100) DEFAULT NULL
) ENGINE=InnoDB;

CREATE TABLE discount_tiers (
    tier_id INT AUTO_INCREMENT PRIMARY KEY,
    tier_name VARCHAR(50) NOT NULL,
    min_spent DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    discount_percent DECIMAL(5,2) NOT NULL DEFAULT 0.00
) ENGINE=InnoDB;

-- Ієрархічний класифікатор медичних препаратів і засобів в одній таблиці
CREATE TABLE med_items (
    item_id INT AUTO_INCREMENT PRIMARY KEY,
    parent_id INT DEFAULT NULL,
    category_id INT DEFAULT NULL,
    manufacturer_id INT DEFAULT NULL,
    sku VARCHAR(40) NOT NULL UNIQUE,
    name VARCHAR(200) NOT NULL,
    description VARCHAR(500) DEFAULT NULL,
    unit VARCHAR(20) NOT NULL DEFAULT 'уп.',
    is_group TINYINT(1) NOT NULL DEFAULT 0,
    base_price DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    retail_price DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT fk_med_items_parent FOREIGN KEY (parent_id) REFERENCES med_items(item_id) ON DELETE SET NULL,
    CONSTRAINT fk_med_items_category FOREIGN KEY (category_id) REFERENCES categories(category_id) ON DELETE SET NULL,
    CONSTRAINT fk_med_items_manufacturer FOREIGN KEY (manufacturer_id) REFERENCES manufacturers(manufacturer_id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE customers (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    tier_id INT DEFAULT NULL,
    full_name VARCHAR(150) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    email VARCHAR(100) DEFAULT NULL,
    total_spent DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    current_discount DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT fk_customers_tier FOREIGN KEY (tier_id) REFERENCES discount_tiers(tier_id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE stock_balances (
    balance_id INT AUTO_INCREMENT PRIMARY KEY,
    pharmacy_id INT NOT NULL,
    item_id INT NOT NULL,
    qty_available INT NOT NULL DEFAULT 0,
    qty_reserved INT NOT NULL DEFAULT 0,
    price_list DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    UNIQUE KEY uq_pharmacy_item (pharmacy_id, item_id),
    CONSTRAINT fk_stock_pharmacy FOREIGN KEY (pharmacy_id) REFERENCES pharmacies(pharmacy_id) ON DELETE CASCADE,
    CONSTRAINT fk_stock_item FOREIGN KEY (item_id) REFERENCES med_items(item_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 2. Документи надходжень, продажів, резервувань, переміщень та інвентаризації
CREATE TABLE supplies (
    supply_id INT AUTO_INCREMENT PRIMARY KEY,
    pharmacy_id INT NOT NULL,
    supplier_id INT NOT NULL,
    doc_number VARCHAR(50) NOT NULL,
    supply_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    total_cost DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT fk_supplies_pharmacy FOREIGN KEY (pharmacy_id) REFERENCES pharmacies(pharmacy_id),
    CONSTRAINT fk_supplies_supplier FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
) ENGINE=InnoDB;

CREATE TABLE supply_items (
    supply_item_id INT AUTO_INCREMENT PRIMARY KEY,
    supply_id INT NOT NULL,
    item_id INT NOT NULL,
    qty INT NOT NULL,
    supply_price DECIMAL(10,2) NOT NULL,
    CONSTRAINT fk_supply_items_supply FOREIGN KEY (supply_id) REFERENCES supplies(supply_id) ON DELETE CASCADE,
    CONSTRAINT fk_supply_items_item FOREIGN KEY (item_id) REFERENCES med_items(item_id)
) ENGINE=InnoDB;

CREATE TABLE receipts (
    receipt_id INT AUTO_INCREMENT PRIMARY KEY,
    pharmacy_id INT NOT NULL,
    customer_id INT DEFAULT NULL,
    receipt_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    discount_applied DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    total_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT fk_receipts_pharmacy FOREIGN KEY (pharmacy_id) REFERENCES pharmacies(pharmacy_id),
    CONSTRAINT fk_receipts_customer FOREIGN KEY (customer_id) REFERENCES customers(customer_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- Партиціонована таблиця позицій чеків (рефакторинг)
CREATE TABLE receipt_items (
    receipt_item_id INT NOT NULL AUTO_INCREMENT,
    receipt_id INT NOT NULL,
    item_id INT NOT NULL,
    qty INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    line_total DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    PRIMARY KEY (receipt_item_id),
    KEY idx_ri_receipt (receipt_id),
    KEY idx_ri_item (item_id)
) ENGINE=InnoDB
PARTITION BY RANGE (receipt_item_id) (
    PARTITION p0 VALUES LESS THAN (100000),
    PARTITION p1 VALUES LESS THAN (500000),
    PARTITION p2 VALUES LESS THAN MAXVALUE
);

CREATE TABLE reservations (
    reservation_id INT AUTO_INCREMENT PRIMARY KEY,
    pharmacy_id INT NOT NULL,
    item_id INT NOT NULL,
    customer_id INT NOT NULL,
    qty INT NOT NULL,
    reserved_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expires_at DATETIME NOT NULL,
    status ENUM('ACTIVE', 'COMPLETED', 'CANCELLED') NOT NULL DEFAULT 'ACTIVE',
    CONSTRAINT fk_res_pharmacy FOREIGN KEY (pharmacy_id) REFERENCES pharmacies(pharmacy_id),
    CONSTRAINT fk_res_item FOREIGN KEY (item_id) REFERENCES med_items(item_id),
    CONSTRAINT fk_res_customer FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
) ENGINE=InnoDB;

CREATE TABLE transfers (
    transfer_id INT AUTO_INCREMENT PRIMARY KEY,
    from_pharmacy_id INT NOT NULL,
    to_pharmacy_id INT NOT NULL,
    transfer_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status ENUM('IN_TRANSIT', 'COMPLETED', 'CANCELLED') NOT NULL DEFAULT 'IN_TRANSIT',
    CONSTRAINT fk_tr_from FOREIGN KEY (from_pharmacy_id) REFERENCES pharmacies(pharmacy_id),
    CONSTRAINT fk_tr_to FOREIGN KEY (to_pharmacy_id) REFERENCES pharmacies(pharmacy_id),
    CONSTRAINT chk_tr_diff_pharm CHECK (from_pharmacy_id <> to_pharmacy_id)
) ENGINE=InnoDB;

CREATE TABLE transfer_items (
    transfer_item_id INT AUTO_INCREMENT PRIMARY KEY,
    transfer_id INT NOT NULL,
    item_id INT NOT NULL,
    qty INT NOT NULL,
    CONSTRAINT fk_ti_transfer FOREIGN KEY (transfer_id) REFERENCES transfers(transfer_id) ON DELETE CASCADE,
    CONSTRAINT fk_ti_item FOREIGN KEY (item_id) REFERENCES med_items(item_id)
) ENGINE=InnoDB;

CREATE TABLE inventory_acts (
    inv_id INT AUTO_INCREMENT PRIMARY KEY,
    pharmacy_id INT NOT NULL,
    inv_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    responsible_name VARCHAR(120) NOT NULL,
    status ENUM('DRAFT', 'POSTED') NOT NULL DEFAULT 'DRAFT',
    CONSTRAINT fk_inv_pharmacy FOREIGN KEY (pharmacy_id) REFERENCES pharmacies(pharmacy_id)
) ENGINE=InnoDB;

CREATE TABLE inventory_items (
    inv_item_id INT AUTO_INCREMENT PRIMARY KEY,
    inv_id INT NOT NULL,
    item_id INT NOT NULL,
    book_qty INT NOT NULL DEFAULT 0,
    fact_qty INT NOT NULL DEFAULT 0,
    diff_qty INT NOT NULL DEFAULT 0,
    CONSTRAINT fk_ii_inv FOREIGN KEY (inv_id) REFERENCES inventory_acts(inv_id) ON DELETE CASCADE,
    CONSTRAINT fk_ii_item FOREIGN KEY (item_id) REFERENCES med_items(item_id)
) ENGINE=InnoDB;

-- 3. Користувачі системи та журнал аудиту
CREATE TABLE system_users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    login VARCHAR(60) NOT NULL UNIQUE,
    password_cipher VARBINARY(255) DEFAULT NULL,
    password_hex VARCHAR(255) DEFAULT NULL,
    full_name VARCHAR(150) NOT NULL,
    role_name ENUM('guest', 'pharmacist', 'manager', 'admin') NOT NULL DEFAULT 'pharmacist',
    pharmacy_id INT DEFAULT NULL,
    CONSTRAINT fk_users_pharmacy FOREIGN KEY (pharmacy_id) REFERENCES pharmacies(pharmacy_id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE audit_log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    table_name VARCHAR(64) NOT NULL,
    record_id INT NOT NULL,
    action_type VARCHAR(20) NOT NULL,
    details VARCHAR(500) DEFAULT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 4. Додаткові індекси
CREATE INDEX idx_med_items_name ON med_items (name);
CREATE INDEX idx_med_items_parent ON med_items (parent_id);
CREATE INDEX idx_receipts_date ON receipts (receipt_date);
CREATE INDEX idx_customers_phone ON customers (phone);

-- 5. Представлення (VIEW)
CREATE OR REPLACE VIEW v_pharmacy_price_list AS
SELECT
    p.pharmacy_id,
    p.name AS pharmacy_name,
    m.item_id,
    m.parent_id,
    m.sku,
    m.name AS item_name,
    c.name AS category_name,
    mf.name AS manufacturer_name,
    m.unit,
    sb.price_list,
    sb.qty_available,
    sb.qty_reserved
FROM stock_balances sb
JOIN pharmacies p ON p.pharmacy_id = sb.pharmacy_id
JOIN med_items m ON m.item_id = sb.item_id
LEFT JOIN categories c ON c.category_id = m.category_id
LEFT JOIN manufacturers mf ON mf.manufacturer_id = m.manufacturer_id
WHERE m.is_group = 0;

CREATE OR REPLACE VIEW v_pharmacy_inventory_act AS
SELECT
    ii.inv_item_id,
    ia.inv_id,
    ia.inv_date,
    ia.status,
    ia.responsible_name,
    p.name AS pharmacy_name,
    m.sku,
    m.name AS item_name,
    ii.book_qty,
    ii.fact_qty,
    ii.diff_qty
FROM inventory_items ii
JOIN inventory_acts ia ON ia.inv_id = ii.inv_id
JOIN pharmacies p ON p.pharmacy_id = ia.pharmacy_id
JOIN med_items m ON m.item_id = ii.item_id;

-- 6. Тригери та збережені процедури / функції
DELIMITER $$

CREATE TRIGGER trg_receipt_items_bi
BEFORE INSERT ON receipt_items
FOR EACH ROW
BEGIN
    DECLARE v_retail DECIMAL(10,2);
    IF NEW.unit_price IS NULL OR NEW.unit_price = 0 THEN
        SELECT retail_price INTO v_retail FROM med_items WHERE item_id = NEW.item_id;
        SET NEW.unit_price = COALESCE(v_retail, 0.00);
    END IF;
    SET NEW.line_total = ROUND(NEW.qty * NEW.unit_price, 2);
END$$

CREATE TRIGGER trg_receipt_items_bu
BEFORE UPDATE ON receipt_items
FOR EACH ROW
BEGIN
    SET NEW.line_total = ROUND(NEW.qty * NEW.unit_price, 2);
END$$

CREATE TRIGGER trg_receipt_items_ai
AFTER INSERT ON receipt_items
FOR EACH ROW
BEGIN
    DECLARE v_pharmacy_id INT;
    DECLARE v_customer_id INT;
    DECLARE v_discount DECIMAL(5,2);
    DECLARE v_subtotal DECIMAL(12,2);
    DECLARE v_new_total DECIMAL(12,2);
    DECLARE v_new_spent DECIMAL(12,2);
    DECLARE v_new_disc DECIMAL(5,2);

    SELECT pharmacy_id, customer_id, discount_applied
    INTO v_pharmacy_id, v_customer_id, v_discount
    FROM receipts
    WHERE receipt_id = NEW.receipt_id;

    UPDATE stock_balances
    SET qty_available = GREATEST(qty_available - NEW.qty, 0)
    WHERE pharmacy_id = v_pharmacy_id AND item_id = NEW.item_id;

    SELECT COALESCE(SUM(line_total), 0.00) INTO v_subtotal
    FROM receipt_items
    WHERE receipt_id = NEW.receipt_id;

    SET v_new_total = ROUND(v_subtotal * (1 - COALESCE(v_discount, 0.00) / 100), 2);

    UPDATE receipts
    SET total_amount = v_new_total
    WHERE receipt_id = NEW.receipt_id;

    IF v_customer_id IS NOT NULL THEN
        SELECT COALESCE(SUM(total_amount), 0.00) INTO v_new_spent
        FROM receipts
        WHERE customer_id = v_customer_id;

        SELECT COALESCE(MAX(discount_percent), 0.00) INTO v_new_disc
        FROM discount_tiers
        WHERE min_spent <= v_new_spent;

        UPDATE customers
        SET total_spent = v_new_spent,
            current_discount = v_new_disc
        WHERE customer_id = v_customer_id;
    END IF;

    INSERT INTO audit_log (table_name, record_id, action_type, details)
    VALUES ('receipt_items', NEW.receipt_item_id, 'INSERT',
            CONCAT('Чек #', NEW.receipt_id, ', товар ID=', NEW.item_id, ', к-сть=', NEW.qty, ', сума=', NEW.line_total));
END$$

CREATE TRIGGER trg_supply_items_ai
AFTER INSERT ON supply_items
FOR EACH ROW
BEGIN
    DECLARE v_pharmacy_id INT;
    DECLARE v_cat_markup DECIMAL(5,2);
    DECLARE v_mfg_markup DECIMAL(5,2);
    DECLARE v_calc_price DECIMAL(10,2);

    SELECT pharmacy_id INTO v_pharmacy_id
    FROM supplies
    WHERE supply_id = NEW.supply_id;

    SELECT COALESCE(c.markup_percent, 15.00), COALESCE(mf.markup_percent, 10.00)
    INTO v_cat_markup, v_mfg_markup
    FROM med_items m
    LEFT JOIN categories c ON c.category_id = m.category_id
    LEFT JOIN manufacturers mf ON mf.manufacturer_id = m.manufacturer_id
    WHERE m.item_id = NEW.item_id;

    SET v_calc_price = ROUND(NEW.supply_price * (1 + v_cat_markup / 100) * (1 + v_mfg_markup / 100), 2);

    INSERT INTO stock_balances (pharmacy_id, item_id, qty_available, qty_reserved, price_list)
    VALUES (v_pharmacy_id, NEW.item_id, NEW.qty, 0, v_calc_price)
    ON DUPLICATE KEY UPDATE
        qty_available = qty_available + NEW.qty,
        price_list = v_calc_price;

    UPDATE med_items
    SET base_price = NEW.supply_price,
        retail_price = v_calc_price
    WHERE item_id = NEW.item_id;

    UPDATE supplies
    SET total_cost = (
        SELECT COALESCE(SUM(qty * supply_price), 0.00)
        FROM supply_items
        WHERE supply_id = NEW.supply_id
    )
    WHERE supply_id = NEW.supply_id;

    INSERT INTO audit_log (table_name, record_id, action_type, details)
    VALUES ('supply_items', NEW.supply_item_id, 'INSERT',
            CONCAT('Поставка #', NEW.supply_id, ', товар ID=', NEW.item_id, ', к-сть=', NEW.qty, ', ціна=', NEW.supply_price));
END$$

CREATE TRIGGER trg_inventory_items_bi
BEFORE INSERT ON inventory_items
FOR EACH ROW
BEGIN
    SET NEW.diff_qty = NEW.fact_qty - NEW.book_qty;
END$$

CREATE TRIGGER trg_inventory_items_bu
BEFORE UPDATE ON inventory_items
FOR EACH ROW
BEGIN
    SET NEW.diff_qty = NEW.fact_qty - NEW.book_qty;
END$$

CREATE FUNCTION fn_apply_discount(p_amount DECIMAL(12,2), p_discount DECIMAL(5,2))
RETURNS DECIMAL(12,2)
DETERMINISTIC
BEGIN
    RETURN ROUND(p_amount * (1 - COALESCE(p_discount, 0.00) / 100), 2);
END$$

CREATE PROCEDURE sp_reserve_item(
    IN p_pharmacy_id INT,
    IN p_item_id INT,
    IN p_customer_id INT,
    IN p_qty INT,
    IN p_hours_valid INT
)
BEGIN
    DECLARE v_avail INT;

    SELECT qty_available INTO v_avail
    FROM stock_balances
    WHERE pharmacy_id = p_pharmacy_id AND item_id = p_item_id;

    IF v_avail IS NULL OR v_avail < p_qty THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Недостатньо доступного товару в аптеці для резервування';
    END IF;

    UPDATE stock_balances
    SET qty_available = qty_available - p_qty,
        qty_reserved = qty_reserved + p_qty
    WHERE pharmacy_id = p_pharmacy_id AND item_id = p_item_id;

    INSERT INTO reservations (pharmacy_id, item_id, customer_id, qty, expires_at, status)
    VALUES (p_pharmacy_id, p_item_id, p_customer_id, p_qty,
            DATE_ADD(NOW(), INTERVAL p_hours_valid HOUR), 'ACTIVE');
END$$

CREATE PROCEDURE sp_transfer_item(
    IN p_from_pharmacy_id INT,
    IN p_to_pharmacy_id INT,
    IN p_item_id INT,
    IN p_qty INT
)
BEGIN
    DECLARE v_avail INT;
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_transfer_id INT;

    IF p_from_pharmacy_id = p_to_pharmacy_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Аптека-відправник та аптека-отримувач мають відрізнятися';
    END IF;

    SELECT qty_available, price_list INTO v_avail, v_price
    FROM stock_balances
    WHERE pharmacy_id = p_from_pharmacy_id AND item_id = p_item_id;

    IF v_avail IS NULL OR v_avail < p_qty THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Недостатньо товару в аптеці-відправнику для переміщення';
    END IF;

    UPDATE stock_balances
    SET qty_available = qty_available - p_qty
    WHERE pharmacy_id = p_from_pharmacy_id AND item_id = p_item_id;

    INSERT INTO stock_balances (pharmacy_id, item_id, qty_available, qty_reserved, price_list)
    VALUES (p_to_pharmacy_id, p_item_id, p_qty, 0, COALESCE(v_price, 0.00))
    ON DUPLICATE KEY UPDATE
        qty_available = qty_available + p_qty;

    INSERT INTO transfers (from_pharmacy_id, to_pharmacy_id, status)
    VALUES (p_from_pharmacy_id, p_to_pharmacy_id, 'COMPLETED');

    SET v_transfer_id = LAST_INSERT_ID();

    INSERT INTO transfer_items (transfer_id, item_id, qty)
    VALUES (v_transfer_id, p_item_id, p_qty);
END$$

CREATE PROCEDURE sp_create_inventory_act(
    IN p_pharmacy_id INT,
    IN p_responsible_name VARCHAR(120)
)
BEGIN
    DECLARE v_inv_id INT;

    INSERT INTO inventory_acts (pharmacy_id, responsible_name, status)
    VALUES (p_pharmacy_id, p_responsible_name, 'DRAFT');

    SET v_inv_id = LAST_INSERT_ID();

    INSERT INTO inventory_items (inv_id, item_id, book_qty, fact_qty, diff_qty)
    SELECT v_inv_id, item_id, qty_available, qty_available, 0
    FROM stock_balances
    WHERE pharmacy_id = p_pharmacy_id;
END$$

CREATE PROCEDURE sp_encrypt_user_passwords(IN p_secret_key VARCHAR(100))
BEGIN
    UPDATE system_users
    SET password_cipher = AES_ENCRYPT(COALESCE(password_hex, 'ChangeMe123!'), p_secret_key),
        password_hex = HEX(AES_ENCRYPT(COALESCE(password_hex, 'ChangeMe123!'), p_secret_key))
    WHERE password_hex IS NOT NULL;
END$$

CREATE PROCEDURE sp_decrypt_user_password(IN p_user_id INT, IN p_secret_key VARCHAR(100))
BEGIN
    SELECT user_id, login, full_name, role_name,
           CAST(AES_DECRYPT(password_cipher, p_secret_key) AS CHAR) AS decrypted_value
    FROM system_users
    WHERE user_id = p_user_id;
END$$

CREATE EVENT IF NOT EXISTS ev_cancel_expired_reservations
ON SCHEDULE EVERY 1 HOUR
STARTS CURRENT_TIMESTAMP
DO
BEGIN
    UPDATE stock_balances sb
    JOIN reservations r ON r.pharmacy_id = sb.pharmacy_id AND r.item_id = sb.item_id
    SET sb.qty_reserved = GREATEST(sb.qty_reserved - r.qty, 0),
        sb.qty_available = sb.qty_available + r.qty,
        r.status = 'CANCELLED'
    WHERE r.status = 'ACTIVE' AND r.expires_at < NOW();
END$$

DELIMITER ;

-- 7. Тестові дані
INSERT INTO pharmacies (name, address, phone) VALUES
('Аптека №1 «Центральна»', 'м. Харків, вул. Сумська, 25', '+380501112233'),
('Аптека №2 «Наукова»', 'м. Харків, пр. Науки, 14', '+380502223344'),
('Аптека №3 «Салтівська»', 'м. Харків, пр. Тракторобудівників, 80', '+380503334455');

INSERT INTO categories (name, description, markup_percent) VALUES
('Лікарські засоби', 'Медикаменти рецептурного та безрецептурного відпуску', 18.00),
('Знеболювальні та протизапальні', 'Анальгетики, жарознижувальні, НПЗЗ', 15.00),
('Антисептики та перев’язувальні', 'Засоби обробки ран, бинти, пластирі', 20.00),
('Вітаміни та БАДи', 'Вітамінні комплекси та дієтичні добавки', 25.00);

INSERT INTO manufacturers (name, country, phone, markup_percent) VALUES
('Фармак', 'Україна', '+380444968787', 10.00),
('Дарниця', 'Україна', '+380445381040', 12.00),
('Bayer', 'Німеччина', '+380442203300', 14.00);

INSERT INTO suppliers (name, address, phone, email) VALUES
('БаДМ', 'м. Дніпро, вул. Панікахи, 2', '+380567470101', 'orders@badm.ua'),
('Оптіма-Фарм', 'м. Київ, вул. Кіквідзе, 18в', '+380444905353', 'sales@optimapharm.ua');

INSERT INTO discount_tiers (tier_name, min_spent, discount_percent) VALUES
('Базовий', 0.00, 0.00),
('Срібний', 1500.00, 3.00),
('Золотий', 5000.00, 7.00),
('Платиновий', 15000.00, 12.00);

INSERT INTO med_items (item_id, parent_id, category_id, manufacturer_id, sku, name, description, unit, is_group, base_price, retail_price) VALUES
(1, NULL, 1, NULL, 'GRP-MED', 'Лікарські засоби', 'Коренева група медичних препаратів', 'гр.', 1, 0.00, 0.00),
(2, 1, 2, NULL, 'GRP-ANALG', 'Знеболювальні та жарознижувальні', 'Підгрупа засобів від болю та жару', 'гр.', 1, 0.00, 0.00),
(3, 1, 3, NULL, 'GRP-ANTIS', 'Антисептики та перев’язувальні матеріали', 'Підгрупа засобів обробки та перев’язки', 'гр.', 1, 0.00, 0.00),
(4, 2, 2, 1, 'MED-001', 'Ібупрофен-Фармак 200 мг №20', 'Протизапальний та знеболювальний засіб', 'уп.', 0, 55.00, 73.15),
(5, 2, 2, 2, 'MED-002', 'Парацетамол-Дарниця 500 мг №10', 'Жарознижувальний та знеболювальний засіб', 'уп.', 0, 28.00, 37.80),
(6, 3, 3, 3, 'MED-003', 'Бепантен Плюс крем 5% 30 г', 'Засіб для загоєння та дезінфекції шкіри', 'туба', 0, 180.00, 248.40);

INSERT INTO customers (tier_id, full_name, phone, email, total_spent, current_discount) VALUES
(1, 'Коваленко Олена Сергіївна', '+380671234567', 'olena.kov@example.com', 450.00, 0.00),
(2, 'Мельник Тарас Ігорович', '+380939876543', 'taras.mel@example.com', 2400.00, 3.00);

INSERT INTO stock_balances (pharmacy_id, item_id, qty_available, qty_reserved, price_list) VALUES
(1, 4, 120, 10, 73.15),
(1, 5, 200, 0, 37.80),
(1, 6, 45, 5, 248.40),
(2, 4, 80, 0, 73.15),
(3, 5, 95, 5, 37.80);

INSERT INTO system_users (login, password_cipher, password_hex, full_name, role_name, pharmacy_id) VALUES
('admin', NULL, 'AdminPass2026!', 'Дітріх І.О. (Адміністратор)', 'admin', NULL),
('manager1', NULL, 'ManagerPass2026!', 'Сидоренко Марія Петрівна', 'manager', 1),
('pharmacist1', NULL, 'PharmPass2026!', 'Бондар Андрій Миколайович', 'pharmacist', 1);

CALL sp_encrypt_user_passwords('ApotekaSecretKey2026');
CALL sp_create_inventory_act(1, 'Дітріх І.О.');
