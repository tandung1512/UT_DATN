-- =============================================================================
-- 1. PHÂN HỆ NGƯỜI DÙNG & GIAN HÀNG (USERS & STORES)
-- =============================================================================

CREATE TABLE users (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    email NVARCHAR(255) NOT NULL UNIQUE,
    password_hash NVARCHAR(255) NOT NULL,
    full_name NVARCHAR(100) NOT NULL,
    phone_number NVARCHAR(20) UNIQUE,
    avatar_url NVARCHAR(MAX),
    role NVARCHAR(20) DEFAULT 'CUSTOMER' CHECK (role IN ('ADMIN', 'VENDOR', 'CUSTOMER')),
    status NVARCHAR(20) DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'INACTIVE', 'BANNED')),
    created_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET()
);

CREATE TABLE user_addresses (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    user_id BIGINT NOT NULL FOREIGN KEY REFERENCES users(id) ON DELETE CASCADE,
    recipient_name NVARCHAR(100) NOT NULL,
    phone_number NVARCHAR(20) NOT NULL,
    province_city NVARCHAR(100) NOT NULL,
    district NVARCHAR(100) NOT NULL,
    ward NVARCHAR(100) NOT NULL,
    detail_address NVARCHAR(MAX) NOT NULL,
    is_default BIT DEFAULT 0,
    created_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET()
);

CREATE TABLE stores (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    owner_id BIGINT NOT NULL UNIQUE FOREIGN KEY REFERENCES users(id),
    name NVARCHAR(150) NOT NULL,
    slug NVARCHAR(150) NOT NULL UNIQUE,
    logo_url NVARCHAR(MAX),
    banner_url NVARCHAR(MAX),
    description NVARCHAR(MAX),
    commission_rate DECIMAL(5,2) DEFAULT 5.00 CHECK (commission_rate >= 0 AND commission_rate <= 100),
    rating_avg DECIMAL(3,2) DEFAULT 0.00,
    status NVARCHAR(20) DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'ACTIVE', 'SUSPENDED', 'CLOSED')),
    created_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET()
);

CREATE TABLE store_bank_accounts (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    store_id BIGINT NOT NULL FOREIGN KEY REFERENCES stores(id) ON DELETE CASCADE,
    bank_name NVARCHAR(100) NOT NULL,
    account_number NVARCHAR(50) NOT NULL,
    account_holder_name NVARCHAR(100) NOT NULL,
    branch_name NVARCHAR(100),
    is_default BIT DEFAULT 1,
    created_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET()
);

-- =============================================================================
-- 2. PHÂN HỆ SAN PHẨM & TỒN KHO (CATALOG & INVENTORY)
-- =============================================================================

CREATE TABLE categories (
    id INT IDENTITY(1,1) PRIMARY KEY,
    parent_id INT FOREIGN KEY REFERENCES categories(id),
    name NVARCHAR(100) NOT NULL,
    slug NVARCHAR(100) NOT NULL UNIQUE,
    icon_url NVARCHAR(MAX),
    is_active BIT DEFAULT 1
);

CREATE TABLE brands (
    id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    slug NVARCHAR(100) NOT NULL UNIQUE,
    logo_url NVARCHAR(MAX)
);

CREATE TABLE products (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    store_id BIGINT NOT NULL FOREIGN KEY REFERENCES stores(id) ON DELETE CASCADE,
    category_id INT NOT NULL FOREIGN KEY REFERENCES categories(id),
    brand_id INT FOREIGN KEY REFERENCES brands(id) ON DELETE SET NULL,
    name NVARCHAR(255) NOT NULL,
    slug NVARCHAR(255) NOT NULL,
    description NVARCHAR(MAX),
    thumbnail_url NVARCHAR(MAX) NOT NULL,
    status NVARCHAR(20) DEFAULT 'DRAFT' CHECK (status IN ('DRAFT', 'PUBLISHED', 'UNLISTED')),
    view_count BIGINT DEFAULT 0,
    sold_count BIGINT DEFAULT 0,
    rating_avg DECIMAL(3,2) DEFAULT 0.00,
    created_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET(),
    CONSTRAINT UQ_store_product_slug UNIQUE (store_id, slug)
);

CREATE TABLE product_variants (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    product_id BIGINT NOT NULL FOREIGN KEY REFERENCES products(id) ON DELETE CASCADE,
    sku NVARCHAR(100) NOT NULL UNIQUE,
    price DECIMAL(12,2) NOT NULL CHECK (price >= 0),
    compare_at_price DECIMAL(12,2),
    stock_quantity INT NOT NULL CHECK (stock_quantity >= 0),
    weight_grams INT DEFAULT 200,
    attributes NVARCHAR(MAX) NOT NULL DEFAULT '{}' CHECK (ISJSON(attributes) = 1),
    image_url NVARCHAR(MAX),
    version INT NOT NULL DEFAULT 0, -- Tối ưu khóa bi quan (Optimistic Lock)
    created_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET()
);

CREATE TABLE product_images (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    product_id BIGINT NOT NULL FOREIGN KEY REFERENCES products(id) ON DELETE CASCADE,
    image_url NVARCHAR(MAX) NOT NULL,
    display_order INT DEFAULT 0
);

-- =============================================================================
-- 3. PHÂN HỆ GIỎ HÀNG & MÃ GIẢM GIÁ (CART & PROMOTIONS)
-- =============================================================================

CREATE TABLE carts (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    user_id BIGINT NOT NULL UNIQUE FOREIGN KEY REFERENCES users(id) ON DELETE CASCADE,
    updated_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET()
);

CREATE TABLE cart_items (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    cart_id BIGINT NOT NULL FOREIGN KEY REFERENCES carts(id) ON DELETE CASCADE,
    variant_id BIGINT NOT NULL FOREIGN KEY REFERENCES product_variants(id),
    quantity INT NOT NULL CHECK (quantity > 0),
    is_checked BIT DEFAULT 1,
    created_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET(),
    CONSTRAINT UQ_cart_variant UNIQUE (cart_id, variant_id)
);

CREATE TABLE vouchers (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    store_id BIGINT FOREIGN KEY REFERENCES stores(id) ON DELETE CASCADE,
    code NVARCHAR(50) NOT NULL UNIQUE,
    name NVARCHAR(150) NOT NULL,
    scope NVARCHAR(20) NOT NULL CHECK (scope IN ('PLATFORM', 'STORE', 'SHIPPING')),
    discount_type NVARCHAR(20) NOT NULL CHECK (discount_type IN ('PERCENTAGE', 'FIXED_AMOUNT')),
    discount_value DECIMAL(12,2) NOT NULL CHECK (discount_value > 0),
    max_discount_amount DECIMAL(12,2),
    min_order_value DECIMAL(12,2) DEFAULT 0,
    usage_limit INT NOT NULL,
    usage_per_user INT DEFAULT 1,
    used_count INT DEFAULT 0,
    start_time DATETIMEOFFSET NOT NULL,
    end_time DATETIMEOFFSET NOT NULL,
    is_active BIT DEFAULT 1,
    created_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET()
);

CREATE TABLE user_voucher_histories (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    user_id BIGINT NOT NULL FOREIGN KEY REFERENCES users(id),
    voucher_id BIGINT NOT NULL FOREIGN KEY REFERENCES vouchers(id),
    order_id BIGINT NOT NULL,
    used_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET()
);

-- =============================================================================
-- 4. PHÂN HỆ ĐƠN HÀNG, THANH TOÁN & VẬN CHUYỂN (ORDERS & PAYMENTS)
-- =============================================================================

CREATE TABLE master_orders (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    customer_id BIGINT NOT NULL FOREIGN KEY REFERENCES users(id),
    master_order_code NVARCHAR(50) NOT NULL UNIQUE,
    total_products_price DECIMAL(12,2) NOT NULL,
    total_shipping_fee DECIMAL(12,2) NOT NULL,
    platform_discount_amount DECIMAL(12,2) DEFAULT 0,
    shipping_discount_amount DECIMAL(12,2) DEFAULT 0,
    final_amount DECIMAL(12,2) NOT NULL,
    payment_method NVARCHAR(20) NOT NULL CHECK (payment_method IN ('VNPAY', 'MOMO', 'STRIPE', 'COD')),
    payment_status NVARCHAR(20) DEFAULT 'UNPAID' CHECK (payment_status IN ('UNPAID', 'PROCESSING', 'SUCCESS', 'FAILED', 'REFUNDED')),
    shipping_address_snapshot NVARCHAR(MAX) NOT NULL CHECK (ISJSON(shipping_address_snapshot) = 1),
    created_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET()
);

CREATE TABLE sub_orders (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    master_order_id BIGINT NOT NULL FOREIGN KEY REFERENCES master_orders(id) ON DELETE CASCADE,
    store_id BIGINT NOT NULL FOREIGN KEY REFERENCES stores(id),
    sub_order_code NVARCHAR(50) NOT NULL UNIQUE,
    status NVARCHAR(20) DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'CONFIRMED', 'PROCESSING', 'SHIPPED', 'DELIVERED', 'COMPLETED', 'CANCELLED', 'RETURNED')),
    
    products_price DECIMAL(12,2) NOT NULL,
    shipping_fee DECIMAL(12,2) NOT NULL,
    store_discount_amount DECIMAL(12,2) DEFAULT 0,
    sub_total DECIMAL(12,2) NOT NULL,
    
    commission_rate DECIMAL(5,2) NOT NULL,
    commission_fee DECIMAL(12,2) NOT NULL,
    vendor_earnings DECIMAL(12,2) NOT NULL,
    
    shipping_provider NVARCHAR(100),
    tracking_number NVARCHAR(100),
    created_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET()
);

CREATE TABLE order_items (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    sub_order_id BIGINT NOT NULL FOREIGN KEY REFERENCES sub_orders(id) ON DELETE CASCADE,
    variant_id BIGINT NOT NULL FOREIGN KEY REFERENCES product_variants(id),
    product_name_snapshot NVARCHAR(255) NOT NULL,
    variant_attributes_snapshot NVARCHAR(MAX) NOT NULL CHECK (ISJSON(variant_attributes_snapshot) = 1),
    unit_price DECIMAL(12,2) NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    total_price DECIMAL(12,2) NOT NULL
);

CREATE TABLE payment_transactions (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    master_order_id BIGINT NOT NULL FOREIGN KEY REFERENCES master_orders(id),
    transaction_code NVARCHAR(100) UNIQUE,
    gateway NVARCHAR(20) NOT NULL CHECK (gateway IN ('VNPAY', 'MOMO', 'STRIPE', 'COD')),
    amount DECIMAL(12,2) NOT NULL,
    status NVARCHAR(20) NOT NULL CHECK (status IN ('UNPAID', 'PROCESSING', 'SUCCESS', 'FAILED', 'REFUNDED')),
    gateway_response NVARCHAR(MAX) CHECK (ISJSON(gateway_response) = 1),
    created_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET()
);

-- =============================================================================
-- 5. PHÂN HỆ VÍ VENDOR & ĐÁNH GIÁ (WALLETS & REVIEWS)
-- =============================================================================

CREATE TABLE vendor_wallets (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    store_id BIGINT NOT NULL UNIQUE FOREIGN KEY REFERENCES stores(id) ON DELETE CASCADE,
    balance DECIMAL(12,2) DEFAULT 0.00 CHECK (balance >= 0),
    frozen_balance DECIMAL(12,2) DEFAULT 0.00 CHECK (frozen_balance >= 0),
    updated_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET()
);

CREATE TABLE wallet_transactions (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    wallet_id BIGINT NOT NULL FOREIGN KEY REFERENCES vendor_wallets(id),
    sub_order_id BIGINT FOREIGN KEY REFERENCES sub_orders(id),
    amount DECIMAL(12,2) NOT NULL,
    type NVARCHAR(30) NOT NULL CHECK (type IN ('ORDER_REVENUE', 'COMMISSION_FEE', 'WITHDRAWAL', 'REFUND_DEDUCTION')),
    description NVARCHAR(MAX),
    created_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET()
);

CREATE TABLE payout_requests (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    store_id BIGINT NOT NULL FOREIGN KEY REFERENCES stores(id),
    bank_account_snapshot NVARCHAR(MAX) NOT NULL CHECK (ISJSON(bank_account_snapshot) = 1),
    amount DECIMAL(12,2) NOT NULL CHECK (amount > 0),
    status NVARCHAR(20) DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED', 'COMPLETED')),
    admin_note NVARCHAR(MAX),
    processed_at DATETIMEOFFSET,
    created_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET()
);

CREATE TABLE reviews (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    customer_id BIGINT NOT NULL FOREIGN KEY REFERENCES users(id),
    order_item_id BIGINT NOT NULL UNIQUE FOREIGN KEY REFERENCES order_items(id),
    product_id BIGINT NOT NULL FOREIGN KEY REFERENCES products(id),
    rating INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment NVARCHAR(MAX),
    media_urls NVARCHAR(MAX) DEFAULT '[]' CHECK (ISJSON(media_urls) = 1),
    vendor_reply NVARCHAR(MAX),
    vendor_replied_at DATETIMEOFFSET,
    created_at DATETIMEOFFSET DEFAULT SYSDATETIMEOFFSET()
);
GO

/* Tự động cập nhật mốc thời gian updated_at khi UPDATE */
CREATE TRIGGER trg_users_updated_at ON users AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE u SET updated_at = SYSDATETIMEOFFSET() FROM users u INNER JOIN inserted i ON u.id = i.id;
END;
GO

CREATE TRIGGER trg_stores_updated_at ON stores AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE s SET updated_at = SYSDATETIMEOFFSET() FROM stores s INNER JOIN inserted i ON s.id = i.id;
END;
GO

CREATE TRIGGER trg_products_updated_at ON products AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE p SET updated_at = SYSDATETIMEOFFSET() FROM products p INNER JOIN inserted i ON p.id = i.id;
END;
GO

CREATE TRIGGER trg_product_variants_updated_at ON product_variants AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE pv SET updated_at = SYSDATETIMEOFFSET() FROM product_variants pv INNER JOIN inserted i ON pv.id = i.id;
END;
GO

CREATE TRIGGER trg_master_orders_updated_at ON master_orders AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE mo SET updated_at = SYSDATETIMEOFFSET() FROM master_orders mo INNER JOIN inserted i ON mo.id = i.id;
END;
GO

CREATE TRIGGER trg_sub_orders_updated_at ON sub_orders AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE so SET updated_at = SYSDATETIMEOFFSET() FROM sub_orders so INNER JOIN inserted i ON so.id = i.id;
END;
GO

/* Tự động tính toán lại Điểm đánh giá trung bình (rating_avg) cho Sản phẩm & Shop*/
CREATE TRIGGER trg_AutoUpdateProductAndStoreRating
ON reviews
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Lấy danh sách sản phẩm bị ảnh hưởng
    WITH AffectedProducts AS (
        SELECT product_id FROM inserted
        UNION
        SELECT product_id FROM deleted
    )
    -- Cập nhật rating_avg của sản phẩm
    UPDATE p
    SET rating_avg = ISNULL(calc.AvgRating, 0.00)
    FROM products p
    INNER JOIN AffectedProducts ap ON p.id = ap.product_id
    CROSS APPLY (
        SELECT ROUND(AVG(CAST(rating AS DECIMAL(3,2))), 2) AS AvgRating
        FROM reviews
        WHERE product_id = p.id
    ) calc;

    -- Lấy danh sách các Shop bị ảnh hưởng từ Sản phẩm
    WITH AffectedStores AS (
        SELECT DISTINCT p.store_id
        FROM products p
        INNER JOIN (
            SELECT product_id FROM inserted UNION SELECT product_id FROM deleted
        ) ap ON p.id = ap.product_id
    )
    -- Cập nhật rating_avg của Shop
    UPDATE s
    SET rating_avg = ISNULL(calc.AvgRating, 0.00)
    FROM stores s
    INNER JOIN AffectedStores ast ON s.id = ast.store_id
    CROSS APPLY (
        SELECT ROUND(AVG(CAST(p.rating_avg AS DECIMAL(3,2))), 2) AS AvgRating
        FROM products p
        WHERE p.store_id = s.id AND p.rating_avg > 0
    ) calc;
END;
GO

/* Tự động Hoàn Tồn kho & Giảm Số lượng Đã bán khi Đơn hàng bị Hủy (CANCELLED)*/
CREATE TRIGGER trg_AutoRestoreStockOnCancellation
ON sub_orders
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiểm tra nếu đơn hàng chuyển trạng thái sang CANCELLED
    IF EXISTS (
        SELECT 1 FROM inserted i
        INNER JOIN deleted d ON i.id = d.id
        WHERE i.status = 'CANCELLED' AND d.status <> 'CANCELLED'
    )
    BEGIN
        -- 1. Hoàn trả kho cho Biến thể sản phẩm
        UPDATE pv
        SET stock_quantity = pv.stock_quantity + oi.quantity,
            updated_at = SYSDATETIMEOFFSET()
        FROM product_variants pv
        INNER JOIN order_items oi ON pv.id = oi.variant_id
        INNER JOIN inserted i ON oi.sub_order_id = i.id
        INNER JOIN deleted d ON i.id = d.id
        WHERE i.status = 'CANCELLED' AND d.status <> 'CANCELLED';

        -- 2. Trừ lại lượt bán (sold_count) của Sản phẩm
        UPDATE p
        SET sold_count = CASE WHEN p.sold_count >= oi.quantity THEN p.sold_count - oi.quantity ELSE 0 END,
            updated_at = SYSDATETIMEOFFSET()
        FROM products p
        INNER JOIN product_variants pv ON p.id = pv.product_id
        INNER JOIN order_items oi ON pv.id = oi.variant_id
        INNER JOIN inserted i ON oi.sub_order_id = i.id
        INNER JOIN deleted d ON i.id = d.id
        WHERE i.status = 'CANCELLED' AND d.status <> 'CANCELLED';
    END;
END;
GO
/* Tự động Giải ngân Doanh thu vào Ví Vendor khi Đơn hàng Hoàn tất (COMPLETED)*/
CREATE TRIGGER trg_AutoReleaseVendorWalletEscrow
ON sub_orders
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1 FROM inserted i
        INNER JOIN deleted d ON i.id = d.id
        WHERE i.status = 'COMPLETED' AND d.status <> 'COMPLETED'
    )
    BEGIN
        -- 1. Thêm lịch sử giao dịch tiền vào Ví
        INSERT INTO wallet_transactions (wallet_id, sub_order_id, amount, type, description)
        SELECT 
            vw.id,
            i.id,
            i.vendor_earnings,
            'ORDER_REVENUE',
            N'Giải ngân doanh thu từ đơn hàng con ' + i.sub_order_code
        FROM inserted i
        INNER JOIN deleted d ON i.id = d.id
        INNER JOIN vendor_wallets vw ON vw.store_id = i.store_id
        WHERE i.status = 'COMPLETED' AND d.status <> 'COMPLETED';

        -- 2. Cập nhật số dư Ví Vendor (Trừ tiền tạm giữ, cộng tiền thực nhận)
        UPDATE vw
        SET balance = vw.balance + i.vendor_earnings,
            frozen_balance = CASE 
                WHEN vw.frozen_balance >= i.vendor_earnings THEN vw.frozen_balance - i.vendor_earnings 
                ELSE 0 
            END,
            updated_at = SYSDATETIMEOFFSET()
        FROM vendor_wallets vw
        INNER JOIN inserted i ON vw.store_id = i.store_id
        INNER JOIN deleted d ON i.id = d.id
        WHERE i.status = 'COMPLETED' AND d.status <> 'COMPLETED';
    END;
END;
GO

/*STORED PROCEDURE XỬ LÝ CHECKOUT AN TOÀN TRONG TRANSACTION*/
CREATE PROCEDURE sp_ProcessCheckout
    @CustomerId BIGINT,
    @MasterOrderCode NVARCHAR(50),
    @TotalProductsPrice DECIMAL(12,2),
    @TotalShippingFee DECIMAL(12,2),
    @PlatformDiscount DECIMAL(12,2),
    @ShippingDiscount DECIMAL(12,2),
    @FinalAmount DECIMAL(12,2),
    @PaymentMethod NVARCHAR(20),
    @AddressSnapshot NVARCHAR(MAX),
    @MasterOrderId BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;

    BEGIN TRY
        -- 1. Khởi tạo Master Order
        INSERT INTO master_orders (
            customer_id, master_order_code, total_products_price, total_shipping_fee,
            platform_discount_amount, shipping_discount_amount, final_amount,
            payment_method, payment_status, shipping_address_snapshot
        )
        VALUES (
            @CustomerId, @MasterOrderCode, @TotalProductsPrice, @TotalShippingFee,
            @PlatformDiscount, @ShippingDiscount, @FinalAmount,
            @PaymentMethod, IIF(@PaymentMethod = 'COD', 'UNPAID', 'PROCESSING'), @AddressSnapshot
        );

        SET @MasterOrderId = SCOPE_IDENTITY();

        -- Tự động khởi tạo Ví cho các Shop chưa có Ví (Đảm bảo an toàn)
        INSERT INTO vendor_wallets (store_id, balance, frozen_balance)
        SELECT DISTINCT s.id, 0.00, 0.00
        FROM stores s
        LEFT JOIN vendor_wallets vw ON s.id = vw.store_id
        WHERE vw.id IS NULL;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

/* Tối ưu hoá hệ thống*/
CREATE INDEX idx_products_category ON products(category_id);
CREATE INDEX idx_products_brand ON products(brand_id);
CREATE INDEX idx_products_status_created ON products(status, created_at DESC);
CREATE INDEX idx_variants_product ON product_variants(product_id);

CREATE INDEX idx_master_orders_customer ON master_orders(customer_id);
CREATE INDEX idx_sub_orders_store_status ON sub_orders(store_id, status);
CREATE INDEX idx_sub_orders_master ON sub_orders(master_order_id);

CREATE INDEX idx_vouchers_code_active ON vouchers(code, is_active);
CREATE INDEX idx_wallet_tx_wallet ON wallet_transactions(wallet_id);