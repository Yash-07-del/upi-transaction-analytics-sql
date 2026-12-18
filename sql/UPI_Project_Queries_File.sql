-- Project: UPI Transaction & Payment Analytics System

-- use upi_digital_payment_dataset;
-- 1. Basic SQL & Data Cleaning

-- 1. Retrieve users belonging to a particular city using WHERE, AND, OR, IN and LIKE.
select * from users 
where city in ('Chennai','Pune','Indore','Mumbai') 
and 
full_name like 'A%';

-- 2. Find the top 10 highest-value transactions using ORDER BY and LIMIT.
select txn_id, amount, status, txn_type 
from transactions 
order by amount desc 
limit 10;

-- 3. Identify duplicate phone numbers and missing values across important columns.
select "Duplicate phone number" as issue,phone as value,count(*) as occurences
from users 
where phone is not null
group by phone having count(*) > 1
union all
select "Missing Phone Numbers" as issue,phone as value, count(*) as occurences
from users 
where phone is null
group by phone having count(*) > 0;

-- 4. Use CASE WHEN to classify transactions into Low, Medium and High value.
select txn_type, amount,
case 
when amount < 1000 then "Low"
when amount < 25000 then "Mid"
else "High"
end as classify_transaction
from transactions;

-- 5. Extract year, month and day from transaction dates using date functions.
select year(txn_date) as years, 
month(txn_date) as months, monthname(txn_date) as monthname, 
day(txn_date) as days, dayname(txn_date) as daysname, 
txn_date from transactions;

-- 2. Aggregate Functions & Joins
-- 6. Calculate total transaction amount, average amount and transaction count for each transaction status.
select status, sum(amount) total_amount, avg(amount) avg_amount, count(*) total_transaction 
from transactions
group by status;

-- 7. Find the top 5 cities based on successful transaction volume using GROUP BY and HAVING.
select sum(t.amount) as total_amount, u.city 
from transactions as t join 
users as u on t.payer_id = u.user_id 
where status = 'SUCCESS'
group by u.city
order by total_amount desc limit 5;

-- 8. Display transaction details with payer name, bank name and merchant name using multiple INNER JOIN and LEFT JOIN.
select u.full_name, b.bank_name, m.merchant_name, t.amount
from users as u inner join banks as b on u.bank_id = b.bank_id
join transactions as t on t.payer_id = u.user_id
right join merchants as m on t.merchant_id = m.merchant_id;

-- 9. Find top 10 users who have received the highest number of successful UPI transactions.
select u.full_name Users, count(t.txn_id) No_of_transactions, t.status Status from users as u join transactions as t on u.user_id = t.payer_id
where t.status = 'SUCCESS'
group by u.full_name
order by No_of_transactions desc
limit 10;

-- 10. Find the total successful transaction amount for each merchant category.
select m.category as merchant_category, count(t.txn_id) as total_transactions 
from merchants as m 
join transactions as t on t.merchant_id = m.merchant_id
where t.status = 'SUCCESS'
group by m.category;


-- 3. Subqueries & CTEs
-- 11. Find users whose total transaction amount is greater than the overall average transaction amount using a subquery.
select u.user_id, u.full_name, t.amount from transactions t join users u on t.payer_id = u.user_id
where t.amount > (select avg(amount) from transactions);

-- 12. Find merchants whose transaction value is higher than the average merchant transaction value using a correlated subquery.
select t.merchant_id as Merchant_Id, m.merchant_name as Merchant_Name, t.amount as Transaction_Amount from transactions as t inner join merchants as m on t.merchant_id = m.merchant_id
where t.amount > (select avg(t.amount) from transactions as t inner join merchants as m on t.merchant_id = m.merchant_id);

-- 13. Use a CTE to identify banks with the highest transaction failure percentage.
WITH bank_failure AS (
    SELECT
        b.bank_id,
        b.bank_name,
        COUNT(t.txn_id) AS total_transactions,
        SUM(CASE WHEN t.status = 'FAILED' THEN 1 ELSE 0 END) AS failed_transactions
    FROM banks b
    INNER JOIN users u
        ON b.bank_id = u.bank_id
    INNER JOIN transactions t
        ON u.user_id = t.payer_id
    GROUP BY b.bank_id, b.bank_name
)
SELECT
    bank_id,
    bank_name,
    total_transactions,
    failed_transactions,
    ROUND(
        failed_transactions * 100.0 / total_transactions, 2
    ) AS failure_percentage
FROM bank_failure
ORDER BY failure_percentage DESC;

-- 14. Calculate monthly transaction volume and compare it with the previous month's volume using a CTE.
with monthly_transaction as (
select 
date_format(txn_date, "%Y-%m") as month,
count(*) as total_transaction
from transactions
group by date_format(txn_date, "%Y-%m")
)
select month, total_transaction, 
lag(total_transaction) over(order by month) as previous_month,
total_transaction - lag(total_transaction) over(order by month) as growth
from monthly_transaction order by month;

-- 4. Window Functions

-- 15. Rank the top 3 users in each city based on their successful transaction amount using RANK() or DENSE_RANK().
select user_id, full_name, city, total_amount, dense_rank() over(partition by city order by total_amount desc) as user_rank
from 
(select u.user_id, u.full_name, u.city, sum(t.amount) as total_amount from users u
join transactions t on u.user_id = t.payer_id where t.status = 'SUCCESS'
group by u.user_id, u.full_name, u.city) as user_transactions order by city, user_rank;

-- 16. Use LAG() to compare each user's current transaction amount with their previous transaction.
select payer_id as User_Id, lag(amount) over() Previous_transaction,  amount Current_Transaction from transactions;

-- 17. Calculate a running total of successful transaction amounts for each user using SUM() OVER().
select payer_id, amount, sum(amount) over(partition by payer_id order by txn_date, txn_id) as running_total from transactions
where status = "SUCCESS"
order by payer_id, txn_date, txn_id;


-- 5. Views, Procedures & Functions
-- 18. Create a view containing transaction details, payer name, bank name, merchant name and transaction status.
create view transaction_details as
select u.full_name, b.bank_name, m.merchant_name, t.status from users u join banks b using(bank_id)
join transactions t on t.payer_id = u.user_id 
join merchants m using(merchant_id);

select * from transaction_details;

-- 19. Create a stored procedure that accepts a user ID and returns their complete transaction history.
delimiter //
create procedure users_transaction_history(in user_id int)
begin
select * from transactions where payer_id = user_id;
end //
delimiter ;
call users_transaction_history(50001);

-- 20. Create a stored procedure that accepts a date range and returns transaction count and total transaction value.
delimiter //
create procedure transaction_count_in_range(in start_date date, in end_date date)
begin
select count(*) as total_transactions, sum(amount) as total_transaction_value from transactions 
where txn_date between start_date and end_date;
end //
delimiter ;
call transaction_count_in_range('2024-07-04','2025-09-25');
select sum(amount) from transactions where txn_date between '2024-07-04' and '2025-09-20';
select txn_date from transactions;

-- 21. Create a stored function that accepts an amount and classifies the transaction as Low, Medium, or High value.
delimiter //
create function TransactionCategory(p_amount decimal(12,2))
returns varchar(20)
deterministic
begin
return case
when p_amount < 1000 then 'Low'
when p_amount <= 5000 then 'Medium'
else 'High'
end;
end //
delimiter ;

select TransactionCategory(25000),
TransactionCategory(1000),
TransactionCategory(500),
TransactionCategory(40000) as Category;


-- 6. Triggers, Indexes & Transactions
-- 22. Create an audit table and a trigger that automatically records changes in transaction status.
CREATE TABLE transaction_audit (
    audit_id INT AUTO_INCREMENT PRIMARY KEY,
    txn_id INT,
    old_status VARCHAR(10),
    new_status VARCHAR(10),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

delimiter //
create trigger after_transaction_update
after update on transactions
for each row
begin
	if OLD.status <> NEW.status then
		insert into transaction_audit (txn_id, old_status, new_status)
		values (OLD.txn_id, OLD.status, NEW.status);
	end if; 
end //
delimiter ;

-- 23. Create indexes on frequently searched columns and compare query performance before and after indexing.
explain analyze select * from transactions where payer_id = 50001;
-- '-> Index lookup on transactions using payer_id (payer_id=50001)  (cost=44 rows=283) (actual time=0.0977..0.481 rows=283 loops=1)\n'

create index idx_payer_id on transactions(payer_id);

explain analyze select * from transactions where payer_id = 50001;
-- '-> Index lookup on transactions using idx_payer_id (payer_id=50001)  (cost=44 rows=283) (actual time=0.0689..0.439 rows=283 loops=1)\n'


-- 24. Demonstrate COMMIT and ROLLBACK by updating a dispute's resolution status inside a transaction.
start transaction;
update transactions set status = 'FAILED' where payer_id = 50001;
savepoint sp1;

update transactions set status = 'FAILED' where payer_id = 50051;
savepoint sp2;

rollback to savepoint sp1;

commit;

select * from transactions where payer_id = 50001;



-- 25. Use UNION, INTERSECT and EXCEPT to compare users or transaction-related result sets.
SELECT user_id, full_name
FROM users
WHERE city = 'Bhopal'
UNION
SELECT user_id, full_name
FROM users
WHERE city = 'Indore';

SELECT DISTINCT u.user_id, u.full_name
FROM users u
JOIN transactions t
    ON u.user_id = t.payer_id
WHERE t.status = 'SUCCESS';

SELECT u.user_id, u.full_name
FROM users u
WHERE NOT EXISTS (
    SELECT 1
    FROM transactions t
    WHERE t.payer_id = u.user_id
      AND t.status = 'SUCCESS'
);