/*
Định nghĩa I/O

Đầu vào:
	p_patient_id (INT) → Mã bệnh nhân
	p_amount (DECIMAL) → Số tiền thanh toán

Đầu ra:
	Chuỗi thông báo trạng thái (trả về bằng SELECT hoặc SIGNAL)

*/
/*
Chiến lược 1: Chạy thẳng lệnh cập nhật, chỉ sử dụng cơ chế bắt ngoại lệ (Exception) mặc định của Database để rào lỗi.
	 tiêu chí :
		đơn giản : cao
		an toàn dữ liệu : thấp
        khả năng mở rộng : Hạn chế
        trải nghiệm người dùng : Thông báo lỗi chung chung
Chiến lược 2: Truy xuất và đối chiếu dữ liệu trước. Chủ động ngắt giao dịch và hoàn nguyên trạng thái nếu vi phạm quy tắc,
 chỉ cho phép đi tiếp khi dữ liệu hoàn toàn hợp lệ.
	tiêu chí :
		đơn giản : Trung bình
		an toàn dữ liệu : cao
        khả năng mở rộng : Dễ mở rộng thêm quy tắc
        trải nghiệm người dùng : Thông báo rõ ràng, dễ hiểu
        
Lựa chọn tối ưu: Chiến lược 2 (Kiểm tra trước), vì đảm bảo an toàn tuyệt đối và thông báo rõ ràng cho người dùng.
*/
USE RikkeiClinicDB;


DELIMITER //

CREATE PROCEDURE PayHospitalFee(
    IN p_patient_id INT,
    IN p_amount DECIMAL(18,2)
)
BEGIN
    DECLARE v_balance DECIMAL(18,2);

    -- Lấy số dư ví hiện tại
    SELECT balance INTO v_balance
    FROM Wallets
    WHERE patient_id = p_patient_id;

    START TRANSACTION;

    -- Kiểm tra dữ liệu đầu vào
    IF p_amount <= 0 THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Số tiền thanh toán phải > 0';
    ELSEIF v_balance < p_amount THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Lỗi: Số dư ví không đủ';
    ELSE
        -- Trừ tiền trong ví
        UPDATE Wallets
        SET balance = balance - p_amount
        WHERE patient_id = p_patient_id;

        -- Giảm công nợ
        UPDATE Patient_Invoices
        SET total_due = total_due - p_amount
        WHERE patient_id = p_patient_id;

        COMMIT;

        SELECT 'Đã thanh toán thành công' AS message;
    END IF;
END //

DELIMITER ;

-- Giao dịch hợp lệ
CALL PayHospitalFee(1, 500000);


 -- Chặn lỗi khi số dư ví không đủ
CALL PayHospitalFee(1, 99999999);

-- Bẫy lỗi dữ liệu khi số tiền âm
CALL PayHospitalFee(1, -50000);
