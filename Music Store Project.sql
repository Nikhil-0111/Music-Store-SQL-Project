Create schema music;
use music;

#•	Q1: Find the most senior employee based on job title
SELECT 
    *
FROM
    music.employee
ORDER BY CAST(SUBSTRING(levels, 2) AS UNSIGNED) DESC
LIMIT 1;

#•	Q2: Determine which countries have the most invoices

SELECT 
    billing_country, COUNT(*) AS total_no_bills
FROM
    music.invoice
GROUP BY billing_country;

#•	Q3: Identify the top 3 invoice totals. 

SELECT invoice_id,
    round(total,2)
FROM
    music.invoice
ORDER BY total DESC
LIMIT 3;

/*
•	Q4: Find the city with the highest total
 invoice amount to determine the best location for a promotional event. 
*/
SELECT 
    billing_city, ROUND(SUM(total), 2) as highest_total
FROM
    invoice
GROUP BY billing_city
ORDER BY SUM(total) DESC
limit 1;

/*
•	Q5: Identify the customer who has spent the most money. 
*/

SELECT 
    customer_id, ROUND(SUM(total), 2)
FROM
    invoice
GROUP BY customer_id
ORDER BY SUM(total) DESC
LIMIT 1;


/*
2.	Moderate Level Queries: 
•	Q1: Find the email, first name,
 and last name of customers who listen to Rock music. 
*/
SELECT 
    c.email, c.first_name, c.last_name, g.name
FROM
    customer c
        LEFT JOIN
    invoice i ON c.customer_id = i.customer_id
        JOIN
    invoice_line il ON i.invoice_id = il.invoice_id
        JOIN
    track t ON il.track_id = t.track_id
        JOIN
    genre g ON t.genre_id = g.genre_id
WHERE
    g.name = 'rock';

/*
•	Q2: Identify the top 10 rock artists based on track count. 
o	Hint: Use joins across artist, album, and track and 
filter by the genre Rock. Count tracks per artist.  
*/

SELECT 
    at.name, COUNT(t.track_id) AS no_of_tracks
FROM
    track t
        JOIN
    album2 a ON t.album_id = a.album_id
        JOIN
    artist at ON a.artist_id = at.artist_id
        JOIN
    genre g ON t.genre_id = g.genre_id
WHERE
    g.name = 'rock'
GROUP BY at.name
ORDER BY no_of_tracks DESC
LIMIT 10;

/*
•	Q3: Find all track names that are longer than the average track length. 
o	Hint: Calculate the average length and compare each track’s length to this average. 
*/
SELECT 
    name, milliseconds AS milliseconds
FROM
    track
WHERE
    milliseconds > (SELECT 
            AVG(milliseconds)
        FROM
            track);

/*
3.	Advanced Level Queries: 
•	Q1: Calculate how much each customer has spent on each artist. 
o	Hint: Use a CTE to calculate the earnings per artist from 
invoice_line, then join it with customer, invoice, and artist. 
*/
with artist_earnings as(
select ar.artist_id,ar.name as artist_name,il.invoice_id,
sum(il.unit_price*il.quantity) as artist_revenue
from invoice_line il 
join track t on il.track_id = t.track_id
join album2 al on t.album_id = al.album_id 
join artist ar on al.artist_id = ar.artist_id 
group by artist_id,ar.name,il.invoice_id
) 
select c.customer_id,concat(c.first_name,' ',c.last_name) 
as full_name,
ae.artist_name ,
sum(ae.artist_revenue) as total_spent
from artist_earnings ae 
join invoice i on ae.invoice_id = i.invoice_id
join customer c on i.customer_id = c.customer_id
group by c.customer_id,full_name,artist_name
order by total_spent desc;

/*
•	Q2: Determine the most popular music genre for each country based on purchases. 
o	Hint: Use a CTE or window function to rank genres by purchase count per country. 
*/
with genre_purchase as (select g.name as genre,i.billing_country,
count(g.genre_id) as no_of_purchase
from invoice i join invoice_line il on i.invoice_id = il.invoice_id
join track t on il.track_id = t.track_id 
join genre g on t.genre_id = g.genre_id
group by g.name,i.billing_country),

ranked_genre as (
select genre,billing_country,no_of_purchase,
rank() over (partition by billing_country order by no_of_purchase desc)
as country_rank from genre_purchase) 

select genre,billing_country,no_of_purchase,country_rank from ranked_genre
where country_rank = 1
;

/*
•	Q3: Identify the top-spending customer for each country. 
o	Hint: Calculate the total spending per customer per country and filter for the highest spending. 
*/

with customer_spend as(
select 
i.billing_country,c.customer_id,c.first_name,c.last_name,
sum(i.total) as total_spend
from customer c 
join  invoice i 
on c.customer_id = i.customer_id
group by c.customer_id,
        i.billing_country,
        c.first_name,
        c.last_name)

,ranked_customer as (
select *,rank() over (partition by billing_country order by total_spend desc) as rnk
from customer_spend 
)

select billing_country,customer_id,concat(first_name,' ',last_name) as full_name,total_spend
from ranked_customer where rnk =1
order by billing_country;

