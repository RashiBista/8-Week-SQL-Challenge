CREATE SCHEMA dannys_dinner;
SET search_path = dannys_dinner;


CREATE TABLE sales(
	customer_id VARCHAR(1),
	order_date DATE,
	product_id INTEGER
);

INSERT INTO sales
(customer_id, order_date, product_id)
VALUES
   ('A', '2021-01-01', '1'),
  ('A', '2021-01-01', '2'),
  ('A', '2021-01-07', '2'),
  ('A', '2021-01-10', '3'),
  ('A', '2021-01-11', '3'),
  ('A', '2021-01-11', '3'),
  ('B', '2021-01-01', '2'),
  ('B', '2021-01-02', '2'),
  ('B', '2021-01-04', '1'),
  ('B', '2021-01-11', '1'),
  ('B', '2021-01-16', '3'),
  ('B', '2021-02-01', '3'),
  ('C', '2021-01-01', '3'),
  ('C', '2021-01-01', '3'),
  ('C', '2021-01-07', '3');

SELECT * 
FROM sales;


CREATE TABLE menu(
	product_id INTEGER , 
	product_name VARCHAR(10),
	price INTEGER
);

INSERT INTO menu
(product_id,product_name,price)
VALUES 
(1, 'sushi', 10),
(2, 'curry', 15),
(3, 'ramen', 12);

SELECT * FROM SALES;

CREATE TABLE members(
	customer_id VARCHAR(1),
	join_date DATE
);

INSERT INTO members
(customer_id, join_date)
VALUES
  ('A', '2021-01-07'),
  ('B', '2021-01-09');

---Questions---
--What is the total amount each customer spent at the restaurant?--
SELECT 
 	s.customer_id,
 	sum(m.price) as total_amt
FROM sales s	 
INNER JOIN menu m 
 on s.product_id = m.product_id
GROUP BY(s.customer_id);
-----------------------------------------------------------

---How many days has each customer visited the restaurant?
SELECT 
s.customer_id,
count(DISTINCT order_date) as visited_days
FROM sales s	 
INNER JOIN menu m 
 on s.product_id = m.product_id
GROUP BY(s.customer_id);

----What was the first item from the menu purchased by each customer?--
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

-- SET search_path TO dannys_dinner;

--What is the most purchased item on the menu and how many times was it purchased by all customers?
SELECT
	m. product_name,
	COUNT(s.product_id) AS total_purchased
FROM sales s
INNER JOIN menu m
	ON s.product_id = m.product_id	
GROUP BY product_name
ORDER BY total_purchased DESC
LIMIT 1;

--Which item was the most popular for each customer?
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

--6. Which item was purchased first by the customer after they became a member?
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

---7.Which item was purchased just before the customer became a member?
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

--8.What is the total items and amount spent for each member before they became a member?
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

--9.If each $1 spent equates to 10 points and sushi has a 2x points multiplier - how many points would each customer have?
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

--10.In the first week after a customer joins the program (including their join date) they earn 2x points on all items, not just sushi - how many points do customer A and B have at the end of January?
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


-------------------Extra que-----------------------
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