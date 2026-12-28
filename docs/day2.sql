DROP TABLE IF EXISTS stock_reservation, offer, variant, product;

CREATE TABLE product(
    id SERIAL PRIMARY KEY,
    title VARCHAR NOT NULL,
    brand VARCHAR NOT NULL,
    UNIQUE (title, brand)
);

CREATE TABLE variant(
    product_id INT REFERENCES product(id) NOT NULL,
    id SERIAL PRIMARY KEY, 
    variant_name VARCHAR NOT NULL,
    UNIQUE (product_id, variant_name)
);

CREATE TABLE offer(
    variant_id INT REFERENCES variant(id) NOT NULL,
    id SERIAL PRIMARY KEY,
    stock INT NOT NULL CHECK (stock>=0),
    price_paise INT NOT NULL CHECK (price_paise>0) ,
    delivery_charge INT NOT NULL CHECK (delivery_charge>=0),
    seller VARCHAR NOT NULL,
    UNIQUE (variant_id, seller)
);

CREATE TABLE stock_reservation(
    offer_id INT REFERENCES offer(id) NOT NULL,
    id SERIAL PRIMARY KEY,
    quantity INT CHECK (quantity>0) NOT NULL,
    expiry_time TIMESTAMPTZ NOT NULL
);

INSERT INTO product (title, brand) VALUES
    ('Mixer Grinder 750W', 'Prestige'),
    ('Electric Kettle 1.5L', 'Pigeon');

INSERT INTO variant (product_id, variant_name) VALUES
    (1, 'Red, 3 jar'),
    (1, 'Black, 4 jar'),
    (2, 'Steel');

INSERT INTO offer (variant_id, seller, price_paise, delivery_charge, stock) VALUES
    (1, 'Sahyadri', 349900, 0, 5),
    (1, 'UrbanKart', 339900, 20000, 3),
    (2, 'Sahyadri', 379900, 0, 2),
    (2, 'HomeHub', 359900, 5000, 0),
    (3, 'HomeHub', 89900, 4000, 10);


SELECT product.title, variant.variant_name, offer.price_paise + offer.delivery_charge AS total_price, offer.seller
FROM offer
JOIN variant ON offer.variant_id = variant.id
JOIN product ON variant.product_id = product.id
WHERE offer.stock > 0 AND product.id = 1
ORDER BY total_price ASC;

