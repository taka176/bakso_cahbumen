CREATE DATABASE IF NOT EXISTS db_bakso_cahbumen;
USE db_bakso_cahbumen;

-- 1. Tabel Users
CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role ENUM('admin', 'pelanggan') NOT NULL DEFAULT 'pelanggan',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 2. Tabel Menu
CREATE TABLE IF NOT EXISTS menu (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(150) NOT NULL,
    deskripsi TEXT,
    harga DECIMAL(10,2) NOT NULL,
    foto VARCHAR(255) NULL,
    stok INT NOT NULL DEFAULT 50,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 3. Tabel Pesanan
CREATE TABLE IF NOT EXISTS pesanan (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    kode_pesanan VARCHAR(50) NOT NULL UNIQUE,
    status ENUM('pending', 'diproses', 'selesai', 'dibatalkan') NOT NULL DEFAULT 'pending',
    total_harga DECIMAL(10,2) NOT NULL,
    catatan TEXT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_pesanan_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 4. Tabel Detail Pesanan
CREATE TABLE IF NOT EXISTS detail_pesanan (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pesanan_id INT NOT NULL,
    menu_id INT NOT NULL,
    jumlah INT NOT NULL,
    subtotal DECIMAL(10,2) NOT NULL,
    CONSTRAINT fk_detail_pesanan FOREIGN KEY (pesanan_id) REFERENCES pesanan(id) ON DELETE CASCADE,
    CONSTRAINT fk_detail_menu FOREIGN KEY (menu_id) REFERENCES menu(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- SEED DATA
-- Password akun: admin123 & pelanggan123 (bcrypt cost=10)
INSERT INTO users (nama, email, password, role) VALUES 
('Admin Cahbumen', 'admin@cahbumen.com', '$2b$10$dJVvQKhTRYx9Fng02uZGsucTBgyV9qfcmdgpuEKTOcqpN7cv1FQ9K', 'admin'),
('Pelanggan Setia', 'pelanggan@cahbumen.com', '$2b$10$r8vHcirGJcCtLvcP4ao2V.ALpUJko2zvJrGTdzgaf7tx6S7jD1/fy', 'pelanggan')
ON DUPLICATE KEY UPDATE nama=VALUES(nama), password=VALUES(password), role=VALUES(role);

-- Seed Menu Awal
INSERT INTO menu (nama, deskripsi, harga, foto, stok) VALUES
('Bakso Urat Istimewa', 'Bakso sapi asli dengan isian urat renyah, kuah kaldu rempah gurih.', 22000.00, NULL, 50),
('Bakso Halus Telur', 'Bakso daging sapi halus berukuran besar dengan isian sebutir telur utuh.', 20000.00, NULL, 40),
('Bakso Mercon Pedas', 'Bakso isi cincangan cabai rawit setan super pedas menggugah selera.', 23000.00, NULL, 30),
('Es Teh Manis', 'Teh racikan melati dingin yang segar dan harum.', 5000.00, NULL, 100),
('Es Jeruk Peras', 'Jeruk peras murni dengan es batu dan gula pasir asli.', 7000.00, NULL, 80)
ON DUPLICATE KEY UPDATE id=id;
