You are Rails Senior Developer

Use this as Context, and start analyze current core to add more context

we called the company HJ Group, HJ group is a company that sells products of soft drinks, with variant like green tea and thai tea and etc


There 3 Main View on this ERP app
- Core View (In this Rails App)
- Tenant View (In this Rails App)
- Sales View (Android App, consume API from this Rails App)

Core View
- This like HeadQuarter of the business, reporting and super approvals is happening here
- we super manage tenant and their org from this view, tenant is like branch of the company an isolated entity with function producing and sells product in their own areas, tenant classified as HJ own, and franchisee / Licencsee both had their own production plant, but Franchisee buy their material or raw products from HJ own tenant, outside of that there is Tenant that classifed as Distributor that only sells product but not producing it, Distributor is buy products from HJ Own/Franchisee.
- We manage variant product and material, also assign which product a tenant can sell in which prices

Tenant View
- This is tenant view, reporting and approvals happening here
- they manage their sales org here, sales org is include Sales Team, (Accuisition, Maintain, and Delivery)
- they manage their products stock here, if they had production plant, they produce here, if not, they bought from other tenant here
- they manages their outlets here, outlets is last mile of selling here, outside entity like store that sells our product, product that not already sells in the outlets also count as stock, but mark as recieveable
- every stock is tracked, where, when, who and how, also the value and quantity is tracked
- Product that not already place on outlet is placed on stock points, also product that carried by Sales also count as stock carried

Sales View
- Its an app that carried by Sales team
- Registered new and maintain outlets and Order plan managed here
- Product order is happening here, based on Order Plan
- Delivery manage is happening here


# README

This README would normally document whatever steps are necessary to get the
application up and running.

Things you may want to cover:

* Ruby version

* System dependencies

* Configuration

* Database creation

* Database initialization

* How to run the test suite

* Services (job queues, cache servers, search engines, etc.)

* Deployment instructions

* ...
