create database cntt6_session14;

use cntt6_session14;

create table accounts (
	id int primary key auto_increment,
    customer_name varchar(100) not null,
    balance decimal(10, 2)
);

insert into accounts(customer_name, balance)
values 	('Nguyễn Văn A', 100000),
		('Nguyễn Văn B', 200000);
        
DELIMITER $$

create procedure send_balance(
	in sender_id int,
    in receiver_id int,
    in sen_balance decimal(10, 2)
)

begin
-- Tạo biến để lưu số dư của người gửi
	declare sender_balance decimal(10, 2) default 0;

-- Lấy ra tiền của người gửi
	select balance into sender_balance
    from accounts 
    where id = sender_id;

-- Mô phỏng tình huống chuyển tiền
-- Bắt đầu transaction
start transaction;

-- Trừ tiền từ người gửi
update accounts
set balance = balance - sen_balance
where id = sender_id;

-- Cộng tiền vào người nhận
update accounts
set balance = balance + sen_balance
where id = receiver_id;

-- Kiểm tra xem tài khoản của người dùng có đủ để chuyển không?
	if sender_balance < sen_balance then
		-- Quay lại trạng thái ban đầu
		rollback;
	else 
		-- Xác nhận commit (lưu dữ liệu vào DB)
		commit;
	end if;

end $$

DELIMITER ;

-- Gọi procedure
call send_balance (1, 2, 50000);
	
    
-- Bảng sản phẩm (products)
create table products(
	id int primary key auto_increment,
    name varchar(255) not null,
    stock int not null check (stock >=0),
    price decimal(10, 2) not null
) ENGINE = InnoDB;

-- Bảng ví tiền của người dùng
create table wallets(
	user_id int primary key auto_increment,
    balance decimal(10, 2)  not null check (balance >= 0)
) ENGINE = InnoDB;

-- Bảng đơn hàng
create table orders(
	id int primary key auto_increment,
    user_id int not null,
    product_id int null,
    total_amount decimal(10, 2),
    created_at timestamp default current_timestamp
) ENGINE = InnoDB;

insert into products(name, stock, price)
values 	('Cam', 10, 20000),
		('Táo', 20, 30000),
        ('Dưa hấu', 5, 40000),
        ('Mận', 10, 50000),
		('Dưa chuột', 10, 50000);
        
insert into wallets (user_id, balance)
values 	(1, 100000),
		(2, 0),
        (3, 200000),
        (4, 300000);

-- Các trường hợp cần phải dùng transaction
-- 1. Bị mất mát dữ liệu trong kho hàng

-- Tạo procedure cho chức năng mua hàng
-- Mã sản phẩm (id), Mã người dùng (user_id), Tổng giá tiền (total_amount), Số lượng (stock)

DELIMITER $$

create procedure create_order(
	in p_id int,
    in w_user_id int,
    in o_total_amount decimal(10, 2),
    in p_stock int
)

begin

-- Biến thể hiện số tiền hiện tại mà user đang có
	declare total_money decimal(10, 2);
    
    declare product_of_stock int;
    
    -- Lấy ra tiền của user đang có
    select balance into total_money
    from wallets
    where user_id = w_user_id;
    
    -- Lấy ra số lượng sản phẩm hiện có trong kho
    select stock into product_of_stock
    from products
    where id = p_id;

start transaction;

-- Trừ tồn kho
update products
set stock = stock - p_stock
where id = p_id;

-- Tạo hóa đơn
insert into orders (user_id, product_id, total_amount)
values (w_user_id, p_id, o_total_amount);

-- Trừ tiền của user
update wallets
set balance = balance - o_total_amount
where user_id = w_user_id;

-- Số lượng trong tồn kho phải >= số lượng cần mua & Tiền trong ví của user >= Tông tiền cần mua
	if product_of_stock < p_stock or total_money < o_total_amount then
		rollback;
	else 
		commit;
	end if;
    
end $$

DELIMITER ;

-- Test case chạy đúng
call create_order(1, 1, 10000, 1);

-- Test case chạy sai
call create_order(1, 1, 200000, 10);

-- Lời giải của bài tập tổng hợp
-- Định nghĩa procedure
DELIMITER $$

create procedure ProcessEquipmentPurchase (
	in p_patient_id int,
    in p_product_id int,
    in q_quantity int,
    out message varchar(255)
)

begin

-- Tạo các biến cục bộ
	declare v_stock int;
    declare v_balance decimal(18, 2);
    declare v_wallet_status VARCHAR(20) DEFAULT 'Active';

-- Xử lý các ràng buộc
-- Out of stock: Số lượng mua lớn hơn tồn kho hiện tại. Trả về thông báo: "Thất bại: Kho không đủ sản phẩm".
	select stock into v_stock
    from products
    where product_id = p_product_id;
    
-- Insufficient funds: Số tiền phải trả lớn hơn số dư ví. Trả về thông báo: "Thất bại: Số dư ví không đủ".
	select balance into v_balance
    from wallets
    where patient_id = p_patient_id;
    
-- Locked Account: Trạng thái ví là 'Inactive'. Trả về thông báo: "Thất bại: Ví đang bị khóa".
	select status into v_wallet_status
    from wallets
    where status = 'Active';

-- Định nghĩa transaction

end $$

DELIMITER ;

-- Kịch bản sử dụng dụng
-- (1) Mua hàng hợp lệ
call ProcessEquipmentPurchase(1, 1, 10, @message)

-- (2) Lỗi Out of stock

-- (3) Lỗi Insufficient funds

-- 4) Lỗi Locked Account
