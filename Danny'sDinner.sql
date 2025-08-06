CREATE DATABASE Dannys_Dinner;
-- Create table sales 
CREATE TABLE sales (
  customer_id VARCHAR(1),
  order_date DATE,
  product_id INTEGER);
  
INSERT INTO sales (customer_id, order_date, product_id) VALUES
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
            
SELECT * FROM sales;


-- Create Table menu  
CREATE TABLE menu (
  product_id INTEGER,
  product_name VARCHAR(5),
  price INTEGER);
  
INSERT INTO menu (product_id, product_name, price) VALUES
  ('1', 'sushi', '10'),
  ('2', 'curry', '15'),
  ('3', 'ramen', '12');
  
SELECT * FROM menu;

-- Create table memebers
CREATE TABLE members (
  customer_id VARCHAR(1),
  join_date DATE);
  
INSERT INTO members (customer_id, join_date) VALUES
  ('A', '2021-01-07'),
  ('B', '2021-01-09');

SELECT * FROM members;

/*
1. What is the total amount each customer spent at the restaurant?
2. How many days has each customer visited the restaurant?
3. What was the first item from the menu purchased by each customer?
4. What is the most purchased item on the menu and how many times was it purchased by all customers?
5. Which item was the most popular for each customer?
6. Which item was purchased first by the customer after they became a member?
7. Which item was purchased just before the customer became a member?
8. What is the total items and amount spent for each member before they became a member?
9. If each $1 spent equates to 10 points and sushi has a 2x points multiplier - 
   how many points would each customer have?
10. In the first week after a customer joins the program 
   (including their join date) they earn 2x points on all items, 
   not just sushi - how many points do customer A and B have at the end of January?
*/

-- 1. What is the total amount each customer spent at the restaurant?
 
SELECT customer_id, concat('$', sum(price)) AS total_sales
FROM dannys_dinner.menu
INNER JOIN dannys_dinner.sales ON menu.product_id = sales.product_id
GROUP BY customer_id
ORDER BY customer_id;

-- 2. How many days has each customer visited the restaurant?

SELECT customer_id,
count(DISTINCT order_date) AS visit_count
FROM dannys_dinner.sales
GROUP BY customer_id
ORDER BY customer_id; 

--  3. What was the first item from the menu purchased by each customer?
WITH PURCHASED_RANK AS (
SELECT customer_id, 
order_date,
product_name, 
RANK() over (partition by customer_id order by order_date asc) as rankk
FROM sales LEFT JOIN menu
ON sales.product_id = menu.product_id )

SELECT distinct customer_id,product_name
FROM PURCHASED_RANK 
WHERE rankk =1 ;

-- 4. What is the most purchased item on the menu and how many times was it purchased by all customers?
SELECT product_name AS most_purchased_item,
       count(sales.product_id) AS order_count
FROM dannys_dinner.menu
INNER JOIN dannys_dinner.sales ON menu.product_id = sales.product_id
GROUP BY product_name
ORDER BY order_count DESC
LIMIT 1;


--  5. Which item was the most popular for each customer?

WITH order_info AS
  (SELECT product_name,
          customer_id,
          count(product_name) AS order_count,
          rank() over(PARTITION BY customer_id
                      ORDER BY count(product_name) DESC) AS rank_num
   FROM dannys_dinner.menu
   INNER JOIN dannys_dinner.sales ON menu.product_id = sales.product_id
   GROUP BY customer_id,
            product_name)
SELECT customer_id,
       product_name,
       order_count
FROM order_info
WHERE rank_num =1;
            
            
--  6. Which item was purchased first by the customer after they became a member?

WITH diner_info AS
  (SELECT product_name,
          s.customer_id,
          order_date,
          join_date,
          m.product_id,
          DENSE_RANK() OVER(PARTITION BY s.customer_id
                            ORDER BY s.order_date) AS first_item
   FROM dannys_dinner.menu AS m
   INNER JOIN dannys_dinner.sales AS s ON m.product_id = s.product_id
   INNER JOIN dannys_dinner.members AS mem ON mem.customer_id = s.customer_id
   WHERE order_date >= join_date )
   
SELECT customer_id,
       product_name,
       order_date
FROM diner_info
WHERE first_item=1;


--  7. Which item was purchased just before the customer became a member?

	WITH orderBeforeMember AS (
	  SELECT 
		s.customer_id,
		mn.product_name,
		s.order_date,
		m.join_date,
		DENSE_RANK() OVER(PARTITION BY s.customer_id ORDER BY s.order_date DESC) AS rnk
	  FROM sales s
	  JOIN members m 
		ON s.customer_id = m.customer_id
	  JOIN menu mn 
		ON s.product_id = mn.product_id
	  WHERE s.order_date < m.join_date)
	SELECT 
	  customer_id,
	  product_name,
	  order_date,
	  join_date
	FROM orderBeforeMember
	WHERE rnk = 1;


--  8. What is the total items and amount spent for each member before they became a member?

	SELECT 
	  s.customer_id,
	  COUNT(s.product_id) AS total_items,
	  SUM(mn.price) AS total_spend
	FROM sales s
	JOIN members m 
	  ON s.customer_id = m.customer_id
	JOIN menu mn 
	  ON s.product_id = mn.product_id
	WHERE s.order_date < m.join_date
	GROUP BY s.customer_id;


--  9. If each $1 spent equates to 10 points and sushi has a 2x points multiplier - 
   -- how many points would each customer have?
   
	   WITH CustomerPoints AS (SELECT s.customer_id,
		CASE 
		  WHEN s.customer_id IN (SELECT customer_id FROM members) AND mn.product_name = 'sushi' THEN mn.price*20
		  WHEN s.customer_id IN (SELECT customer_id FROM members) AND mn.product_name != 'sushi' THEN mn.price*10 
		ELSE 0 END AS points
	  FROM menu mn 
	  JOIN sales s
		ON mn.product_id = s.product_id)
	SELECT 
	  customer_id,
	  SUM(points) AS total_points
	FROM CustomerPoints
	GROUP BY customer_id;


-- 10. In the first week after a customer joins the program 
-- (including their join date) they earn 2x points on all items, 
--  not just sushi - how many points do customer A and B have at the end of January?
 
 
	 WITH program_last_day_cte AS
	  (SELECT join_date,
			  DATE_ADD(join_date, INTERVAL 6 DAY) AS program_last_date,
			  customer_id
	   FROM dannys_dinner.members)
	SELECT s.customer_id,
		   SUM(CASE
				   WHEN order_date BETWEEN join_date AND program_last_date THEN price*10*2
				   WHEN order_date NOT BETWEEN join_date AND program_last_date
						AND product_name = 'sushi' THEN price*10*2
				   WHEN order_date NOT BETWEEN join_date AND program_last_date
						AND product_name != 'sushi' THEN price*10
			   END) AS customer_points
	FROM dannys_dinner.menu AS m
	INNER JOIN dannys_dinner.sales AS s ON m.product_id = s.product_id
	INNER JOIN program_last_day_cte AS mem ON mem.customer_id = s.customer_id
	AND order_date <='2021-01-31'
	AND order_date >=join_date
	GROUP BY s.customer_id
	ORDER BY s.customer_id;

 -- Bonus
 /*
  Create basic data tables that Danny and his team can use to quickly 
  derive insights without needing to join the underlying tables using SQL. 
  Fill Member column as 'N' if the purchase was made before becoming a member 
  and 'Y' if the after is amde after joining the membership.
 */
 
 SELECT customer_id,
       order_date,
       product_name,
       price,
       IF(order_date >= join_date, 'Y', 'N') AS member
FROM members
RIGHT JOIN sales USING (customer_id)
INNER JOIN menu USING (product_id)
ORDER BY customer_id,
         order_date;
         
         
/*
  Danny also requires further information about the ranking of customer products,
  but he purposely does not need the ranking for non-member purchases so he expects 
  null ranking values for the records when customers are not yet part of the loyalty
  program.
*/

SELECT customer_id,
       order_date,
       product_name,
       price,
       IF(order_date >= join_date, 'Y', 'N') AS member
FROM members
RIGHT JOIN sales USING (customer_id)
INNER JOIN menu USING (product_id)
ORDER BY customer_id,
         order_date;
 
