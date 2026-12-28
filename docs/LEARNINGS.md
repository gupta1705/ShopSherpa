# Learnings

## Day 1: Git, Docker, TypeScript

### 1. Git repo

Created the repo, connected it to GitHub, committed and pushed.

- `.env` holds my real password, so `.gitignore` keeps it out of Git.
- `.env.example` has the same setting names with a fake password, so anyone who downloads the project knows what to fill in.

### 2. Postgres in Docker (`docker-compose.yml`)

Why: Postgres runs in a container, so I don't have to install it on Windows.

```yaml
services:
  db:
    image: pgvector/pgvector:pg16
    container_name: my_postgres
    ports:
      - "5432:5432"
    environment:
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      POSTGRES_DB: ${POSTGRES_DB}
    volumes:
      - pg_data:/var/lib/postgresql/data

volumes:
  pg_data:
```

- `image`: what to run. This one is Postgres 16 with pgvector included.
- `ports`: laptop port, then container port. It lets my laptop reach the database.
- `environment`: the settings Postgres needs on its first start. `${...}` takes the value from `.env`.
- `volumes` inside `db`: connects the storage to the folder where Postgres saves its data.
- `volumes` at the bottom: declares that the storage exists.
- **Why a volume:** without it, the data is lost when the container is deleted.
- **YAML:** lists use a hyphen (`ports`, `volumes`). Named values use `name: value` (`environment`).

`docker compose up -d` starts it. `docker compose down` removes the container but keeps the data. `down -v` deletes the data too.

### 3. Turned on pgvector

```sql
CREATE EXTENSION vector;
```

Why: it lets Postgres store and compare vectors, which product search needs later. The image includes it, but each database has to turn it on.

### 4. Cheapest offer in stock (`api/src/cheapestOffer.ts`)

```ts
interface Offer {
    name: string;
    pricePaise: number;
    stock: number;
    seller: string;
}
```

- An interface describes what an object must look like. It isn't a class, so there is no `new`.
- The price is in whole paise: 3,499 rupees is `349900`.
- `stock` is a number and not a boolean, because a shop has a count of pieces.

```ts
export function cheapestOffer(arr: Offer[]): Offer | undefined {
    let res: Offer | undefined;

    for (const offer of arr) {
        if (offer.stock > 0) {
            if (res === undefined) {
                res = offer;
            } else {
                if (res.pricePaise > offer.pricePaise) {
                    res = offer;
                }
            }
        }
    }

    return res;
}
```

- `arr: Offer[]`: the input is a list of offers.
- `Offer | undefined`: there may be no answer, if the list is empty or everything is sold out.
- `res` is the best offer so far. It starts as `undefined`.
- The loop skips offers with no stock, takes the first one it finds, then replaces it when another is cheaper.
- `export` lets other files use the function.
- It is not `async`, because it doesn't wait for anything outside the program.

**Mistakes I fixed**

- `typeof(res) == null` is never true, because `typeof` gives text such as `"object"`. Compare the value itself: `res === undefined`.
- `null` and `undefined` are different. The return type said `undefined`, so I couldn't return `null`.

### 5. `await`

Slow work, like asking a database, gives back a Promise first: "the answer will come later". `await` waits for the real answer.

If I forget it, I'm holding the Promise and not the value, and the code carries on before the work is finished.

## Day 2: SQL and locks

All my SQL is in `docs/day2.sql`. It runs in a separate `practice` database, because its first line drops tables. The real app uses the `shopsherpa` database.

### 1. Four tables

```
product  <-  variant  <-  offer  <-  stock_reservation
```

- `product`: the thing itself, like a mixer grinder.
- `variant`: one version of it, like "Red, 3 jar".
- `offer`: one seller's price and stock for one variant.
- `stock_reservation`: stock held for a shopper until a set time.

**Why product and offer are separate:** many sellers can sell the same product at different prices. The product's details are stored once, and each seller gets their own offer.

```sql
CREATE TABLE offer(
    variant_id INT REFERENCES variant(id) NOT NULL,
    id SERIAL PRIMARY KEY,
    stock INT NOT NULL CHECK (stock>=0),
    price_paise INT NOT NULL CHECK (price_paise>0),
    delivery_charge INT NOT NULL CHECK (delivery_charge>=0),
    seller VARCHAR NOT NULL,
    UNIQUE (variant_id, seller)
);
```

- `id SERIAL PRIMARY KEY`: the row's own number. `SERIAL` fills it in: 1, 2, 3...
- `variant_id INT REFERENCES variant(id)`: a foreign key. It says which variant this offer is for, and that variant must exist.
- **Why two ids:** many offers can share a `variant_id`, so it can't identify one offer. `id` can.
- `NOT NULL`: the value can't be empty.
- `CHECK`: blocks bad values. The price must be above 0, but stock and delivery can be 0 (sold out, free delivery).
- `UNIQUE (variant_id, seller)`: the pair can't repeat, so a seller has only one offer per variant.

`DROP TABLE IF EXISTS ...` at the top lets me run the file again from a clean start.

### 2. Join: all offers for one product, cheapest first

```sql
SELECT product.title, variant.variant_name, offer.price_paise + offer.delivery_charge AS total_price, offer.seller
FROM offer
JOIN variant ON offer.variant_id = variant.id
JOIN product ON variant.product_id = product.id
WHERE offer.stock > 0 AND product.id = 1
ORDER BY total_price ASC;
```

- `JOIN ... ON`: connects two tables by matching the foreign key to the id it points to.
- `AS total_price`: names the result of price plus delivery. I sort by this, because a lower price with paid delivery can cost more in total.
- `WHERE`: only product 1, and only offers in stock.
- In the real app the product id comes from the customer. It is sent separately as `$1` and never glued into the SQL text, which prevents SQL injection.

### 3. Transactions and locks

**The problem:** one mixer is left. Two shoppers read the stock at the same time, both see 1, and both think they can buy it.

```sql
BEGIN;
SELECT stock FROM offer WHERE id = 1 FOR UPDATE;
UPDATE offer SET stock = stock - 1 WHERE id = 1;
COMMIT;
```

- `BEGIN` starts a transaction: a group of steps that all happen or none do.
- `FOR UPDATE` locks the row. A second shopper who also uses `FOR UPDATE` has to wait.
- `COMMIT` saves the changes and releases the lock. `ROLLBACK` cancels them.
- When the second shopper's turn comes, they see stock 0, so the item isn't sold twice.

**Mistakes I fixed**

- SQL tables use `( )`, not `{ }`.
- `SERIAL INT` is an error. `SERIAL` is already an integer, and a column has one type.
- I used the title as the primary key. Titles can change or repeat, so each table has its own `id`.
- I stored the product name in `variant` too. It already lives in `product`, and two copies can disagree.
- `pricePaise` becomes `pricepaise` in Postgres, so SQL names use underscores: `price_paise`.
- `CHECK (quantity>0)` still allows an empty value. It needs `NOT NULL` as well.
- My `SELECT` was above the `INSERT`s, so it returned 0 rows. SQL runs from top to bottom.
- When there are several errors, fix the first one first. The others may come from it.
