Data Engineer Tech Assessment
This repository contains my solutions for the Data Engineer technical assessment.

Project Structure
I've organized my work into the following directories:

/PartA_SQL: Contains the SQL scripts for each of the 4 questions.

/PartB_Python: Contains the Python script (data_wrangling.py) that performs the requested data cleaning and analysis tasks.

/PartC_LookerStudio: Contains my notes and the formulas I used to build the dashboard.

/PartD_GA4: Contains my short answers to the GA4 comprehension questions.

/PartE_Architecture: Contains my description for the proposed data architecture.

/data: Contains the sample CSV files I used for the assessment.

Assumptions
To complete the assessment, I made the following assumptions:

All timestamps are in UTC.

I chose to use Google BigQuery Standard SQL for the SQL portion, as mentioned in the document. 

For the Python script, I've assumed that the required libraries (pandas, pytest) are installed.

How to Run
Here are the instructions to run my solutions:


SQL: The queries in the /PartA_SQL folder are written for a compatible SQL dialect and can be run in an environment like the BigQuery Sandbox. 

Python: To run my Python solution, navigate to the /PartB_Python directory and execute python data_wrangling.py. Please ensure the sample CSVs are placed in the root /data directory.