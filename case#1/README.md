# Case Study #1: Danny's Diner

My solution to [Case Study #1](https://8weeksqlchallenge.com/case-study-1/) of Danny Ma's 8 Week SQL Challenge, written in PostgreSQL and run in pgAdmin.

The full script, including table setup, is in [querries/challange_one.sql](querries/challange_one.sql).

## The case

Danny opened a small Japanese restaurant at the start of 2021, selling sushi, curry and ramen. He has a few months of basic sales data and wants to use it to understand his customers: how often they visit, how much they spend and which items they like most. The answers will help him decide whether to expand the customer loyalty program.

## The data

| Table | Columns | Description |
|---|---|---|
| `sales` | `customer_id`, `order_date`, `product_id` | One row per item purchased |
| `menu` | `product_id`, `product_name`, `price` | Name and price of each item |
| `members` | `customer_id`, `join_date` | When a customer joined the loyalty program |

`sales` joins to `menu` on `product_id` and to `members` on `customer_id`. Customers A and B are members; C is not.

## Key findings

- Customer A spent the most ($76), just ahead of B ($74). C spent $36.
- B visited most often, on 6 different days.
- Ramen is the best seller, with 8 of the 15 items sold.
- With double points in the first week of membership, A had 1,370 points and B had 820 at the end of January.

## Questions and solutions

### 1. What is the total amount each customer spent at the restaurant?

```sql
SELECT 
 	s.customer_id,
 	sum(m.price) as total_amt
FROM sales s	 
INNER JOIN menu m 
 on s.product_id = m.product_id
GROUP BY(s.customer_id);
```

![Query output: 1. What is the total amount each customer spent at the restaurant?](images/question_1.jpg)

A spent $76, B $74 and C $36.

### 2. How many days has each customer visited the restaurant?

```sql
SELECT 
s.customer_id,
count(DISTINCT order_date) as visited_days
FROM sales s	 
INNER JOIN menu m 
 on s.product_id = m.product_id
GROUP BY(s.customer_id);
```

![Query output: 2. How many days has each customer visited the restaurant?](images/question_2.jpg)

`COUNT(DISTINCT order_date)` counts several orders on one day as a single visit. A visited on 4 days, B on 6 and C on 2.

### 3. What was the first item from the menu purchased by each customer?

```sql
SELECT  m.product_name, s.customer_id, s.order_date
FROM sales s
INNER JOIN menu m
	ON s.product_id = m.product_id
WHERE s.order_date = (
	SELECT  MIN(s2.order_date)
	FROM sales s2
	WHERE s2.customer_id = s.customer_id
)
ORDER BY s.customer_id;
```

![Query output: 3. What was the first item from the menu purchased by each customer?](images/question_3.jpg)

A bought both sushi and curry on the first day, and the data has no order time to separate them. B started with curry. C bought ramen twice that day, so it appears twice.

### 4. What is the most purchased item on the menu and how many times was it purchased by all customers?

```sql
SELECT
	m. product_name,
	COUNT(s.product_id) AS total_purchased
FROM sales s
INNER JOIN menu m
	ON s.product_id = m.product_id	
GROUP BY product_name
ORDER BY total_purchased DESC
LIMIT 1;
```

![Query output: 4. What is the most purchased item on the menu and how many times was it purchased by all customers?](images/question_4.jpg)

Ramen, purchased 8 times.

### 5. Which item was the most popular for each customer?

```sql
WITH customer_product_count AS (
	SELECT 
		s.customer_id,
		m.product_name,
		COUNT(*) AS total_purchased
	FROM sales s
	INNER JOIN menu m
	ON s.product_id = m.product_id
	GROUP BY 
		s.customer_id,
		m.product_name
),
ranked_product AS(
	SELECT *, 
		RANK() OVER(
			PARTITION BY customer_id
			ORDER BY total_purchased DESC
		) AS popularity_rank
	FROM customer_product_count
)

SELECT
	customer_id,
	product_name,
	total_purchased
FROM ranked_product
WHERE popularity_rank = 1
ORDER BY customer_id;
```

![Query output: 5. Which item was the most popular for each customer?](images/question_5.jpg)

Ramen for A and C. B bought all three items equally often, and `RANK()` keeps those ties.

### 6. Which item was purchased first by the customer after they became a member?

```sql
SELECT
    s.customer_id,
    m.join_date,
    s.order_date,
    mn.product_name
FROM dannys_dinner.sales s
INNER JOIN dannys_dinner.members m
    ON s.customer_id = m.customer_id
INNER JOIN dannys_dinner.menu mn
    ON s.product_id = mn.product_id
WHERE s.order_date = (
    SELECT MIN(s2.order_date)
    FROM dannys_dinner.sales s2
    WHERE s2.customer_id = s.customer_id
      AND s2.order_date >= m.join_date
)
ORDER BY s.customer_id;
```

![Query output: 6. Which item was purchased first by the customer after they became a member?](images/question_6jpg.jpg)

Curry for A and sushi for B. Orders on the join date count as member orders.

### 7. Which item was purchased just before the customer became a member?

```sql
SELECT
    s.customer_id,
    m.join_date,
    s.order_date,
    mn.product_name
FROM dannys_dinner.sales s
INNER JOIN dannys_dinner.members m
    ON s.customer_id = m.customer_id
INNER JOIN dannys_dinner.menu mn
    ON s.product_id = mn.product_id
WHERE s.order_date = (
    SELECT MAX(s2.order_date)
    FROM dannys_dinner.sales s2
    WHERE s2.customer_id = s.customer_id
      AND s2.order_date < m.join_date
)
ORDER BY s.customer_id;
```

![Query output: 7. Which item was purchased just before the customer became a member?](images/question_7.jpg)

Sushi and curry for A (both on the same day), and sushi for B.

### 8. What is the total items and amount spent for each member before they became a member?

```sql
SELECT
    s.customer_id,
    COUNT(*) AS total_items,
	SUM(n.price) AS total_spent
FROM dannys_dinner.sales s
INNER JOIN dannys_dinner.members m
    ON s.customer_id = m.customer_id
INNER JOIN dannys_dinner.menu n
	ON s.product_id = n.product_id
WHERE s.order_date < m.join_date
GROUP BY s.customer_id
ORDER BY s.customer_id;
```

![Query output: 8. What is the total items and amount spent for each member before they became a member?](images/question_8.jpg)

A bought 2 items for $25, and B bought 3 items for $40.

### 9. If each $1 spent equates to 10 points and sushi has a 2x points multiplier, how many points would each customer have?

```sql
SELECT 
	s.customer_id,
	SUM(CASE
		WHEN m.product_name = 'sushi' THEN m.price *20
		ELSE m.price*10
	END )AS points
FROM dannys_dinner.sales s
INNER JOIN dannys_dinner.menu m
	ON s.product_id = m.product_id
GROUP BY s.customer_id
ORDER BY s.customer_id;
```

![Query output: 9. If each $1 spent equates to 10 points and sushi has a 2x points multiplier, how many points would each customer have?](images/question_9.jpg)

A has 860 points, B 940 and C 360.

### 10. In the first week after a customer joins the program (including their join date) they earn 2x points on all items, not just sushi. How many points do customers A and B have at the end of January?

```sql
SELECT
    s.customer_id,
    SUM(
        CASE
            WHEN s.order_date BETWEEN m.join_date
                 AND m.join_date + INTERVAL '6 days'
                THEN n.price * 20

            WHEN n.product_name = 'sushi'
                THEN n.price * 20

            ELSE n.price * 10
        END
    ) AS total_points
FROM dannys_dinner.sales s
INNER JOIN dannys_dinner.members m
    ON s.customer_id = m.customer_id
INNER JOIN dannys_dinner.menu n
    ON s.product_id = n.product_id
WHERE s.order_date <= DATE '2021-01-31'
  AND s.customer_id IN ('A', 'B')
GROUP BY s.customer_id
ORDER BY s.customer_id;
```

![Query output: 10. In the first week after a customer joins the program (including their join date) they earn 2x points on all items, not just sushi. How many points do customers A and B have at the end of January?](images/question_10.jpg)

A has 1,370 points and B has 820. The first week is the join date plus 6 days; outside it, only sushi earns double.

## Bonus question

### Join and rank all the things

```sql
WITH customer_orders AS (
    SELECT
        s.customer_id,
        s.order_date,
        n.product_name,
        n.price,
        CASE
            WHEN s.order_date >= m.join_date THEN 'Y'
            ELSE 'N'
        END AS member
    FROM dannys_dinner.sales s
    INNER JOIN dannys_dinner.menu n
        ON s.product_id = n.product_id
    LEFT JOIN dannys_dinner.members m
        ON s.customer_id = m.customer_id
),

ranked_members AS (
    SELECT
        customer_id,
        order_date,
        product_name,
        price,
        member,
        RANK() OVER (
            PARTITION BY customer_id
            ORDER BY order_date
        ) AS ranking
    FROM customer_orders
    WHERE member = 'Y'
)

SELECT
    customer_id,
    order_date,
    product_name,
    price,
    member,
    NULL::BIGINT AS ranking
FROM customer_orders
WHERE member = 'N'

UNION ALL

SELECT
    customer_id,
    order_date,
    product_name,
    price,
    member,
    ranking
FROM ranked_members

ORDER BY customer_id, order_date, product_name;
```

![Query output: Join and rank all the things](images/extra.jpg)

This builds one table Danny's team can read without writing joins. It flags whether the customer was a member at each purchase and ranks member purchases by date; non-member purchases get a `NULL` ranking. The screenshot shows rows 8 to 15 of 15.

## SQL used

Joins, aggregation, `CASE` expressions, correlated subqueries, CTEs, the `RANK()` window function, date intervals and `UNION ALL`.
