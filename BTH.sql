DROP TABLE IF EXISTS Products;
DROP TABLE IF EXISTS Wallets;

CREATE TABLE Products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100),
    price DECIMAL(10, 2),
    stock INT
);

CREATE TABLE Wallets (
    patient_id INT PRIMARY KEY,
    balance DECIMAL(10, 2),
    status VARCHAR(20) CHECK (status IN ('Active', 'Inactive'))
);

INSERT INTO Products (product_id, product_name, price, stock) VALUES 
(1, 'Máy đo huyết áp', 500.00, 10),
(2, 'Nhiệt kế điện tử', 100.00, 5);

INSERT INTO Wallets (patient_id, balance, status) VALUES 
(101, 2000.00, 'Active'),
(102, 150.00, 'Active'),
(103, 5000.00, 'Inactive');

DELIMITER $$

DROP PROCEDURE IF EXISTS ProcessEquipmentPurchase$$

CREATE PROCEDURE ProcessEquipmentPurchase(
    IN p_patient_id INT,
    IN p_product_id INT,
    IN p_quantity INT,
    OUT p_status_message VARCHAR(255)
)
BEGIN
    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_wallet_balance DECIMAL(10,2);
    DECLARE v_wallet_status VARCHAR(20);
    DECLARE v_total_cost DECIMAL(10,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION 
    BEGIN
        ROLLBACK;
        SET p_status_message = 'Lỗi hệ thống nghiêm trọng: Đã hủy giao dịch.';
    END;

    START TRANSACTION;

    SELECT balance, status INTO v_wallet_balance, v_wallet_status
    FROM Wallets WHERE patient_id = p_patient_id;

    IF v_wallet_status = 'Inactive' THEN
        SET p_status_message = 'Thất bại: Ví đang bị khóa';
        ROLLBACK;
    ELSE
        SELECT stock, price INTO v_stock, v_price
        FROM Products WHERE product_id = p_product_id FOR UPDATE;

        IF p_quantity > v_stock THEN
            SET p_status_message = 'Thất bại: Kho không đủ sản phẩm';
            ROLLBACK;
        ELSE
            SET v_total_cost = p_quantity * v_price;
            
            IF v_total_cost > v_wallet_balance THEN
                SET p_status_message = 'Thất bại: Số dư ví không đủ';
                ROLLBACK;
            ELSE
                UPDATE Products SET stock = stock - p_quantity WHERE product_id = p_product_id;
                UPDATE Wallets SET balance = balance - v_total_cost WHERE patient_id = p_patient_id;

                COMMIT;
                SET p_status_message = 'Thành công: Đã xử lý đơn hàng';
            END IF;
        END IF;
    END IF;
END$$

DELIMITER ;

SET @msg = '';

CALL ProcessEquipmentPurchase(101, 2, 2, @msg);
SELECT 'Kịch bản 1: Mua hàng hợp lệ' AS Kich_Ban, @msg AS Ket_Qua_Tra_Ve; 

CALL ProcessEquipmentPurchase(101, 1, 20, @msg);
SELECT 'Kịch bản 2: Vượt quá tồn kho' AS Kich_Ban, @msg AS Ket_Qua_Tra_Ve; 

CALL ProcessEquipmentPurchase(102, 1, 3, @msg);
SELECT 'Kịch bản 3: Không đủ số dư' AS Kich_Ban, @msg AS Ket_Qua_Tra_Ve; 

CALL ProcessEquipmentPurchase(103, 1, 1, @msg);
SELECT 'Kịch bản 4: Tài khoản bị khóa' AS Kich_Ban, @msg AS Ket_Qua_Tra_Ve;