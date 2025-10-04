import pandas as pd
import pytest

# --- Task 1: Read CSVs and Enforce Schema 
def load_data(data_path="."):
    """Loads CSV files into pandas DataFrames with correct types."""
    # Define data types and date columns for parsing
    users_schema = {'user_id': str, 'country': str}
    orders_schema = {'order_id': str, 'user_id': str, 'total_usd': float, 'status': str}
    events_schema = {'event_id': str, 'user_id': str, 'session_id': str, 'event_name': str, 'event_params': str}

    # Read CSVs with specified types and parse dates
    df_users = pd.read_csv(f"{data_path}/users.csv", dtype=users_schema, parse_dates=['created_at'])
    df_orders = pd.read_csv(f"{data_path}/orders.csv", dtype=orders_schema, parse_dates=['order_ts'])
    df_events = pd.read_csv(f"{data_path}/events.csv", dtype=events_schema, parse_dates=['event_ts'])

    return df_users, df_orders, df_events

# --- Task 2: Clean Data 
def clean_users(df: pd.DataFrame) -> pd.DataFrame:
    """Standardizes country codes in the users DataFrame."""
    df['country'] = df['country'].str.upper().str.slice(0, 2)
    return df

def clean_events(df: pd.DataFrame) -> pd.DataFrame:
    """De-duplicates the events DataFrame by event_id."""
    df.drop_duplicates(subset=['event_id'], keep='first', inplace=True)
    return df

def clean_orders(df: pd.DataFrame) -> pd.DataFrame:
    """Filters for paid orders."""
    return df[df['status'] == 'paid'].copy()

# --- Task 4: Function for Activation
def activation_within_n_days(df_events: pd.DataFrame, df_users: pd.DataFrame, n: int = 7) -> pd.DataFrame:
    """
    Returns a DataFrame indicating if a user activated within N days of creation.
    Activation is defined as a 'signup' or 'purchase' event.
    """
    # Filter for activation events
    activation_events = ['signup', 'purchase']
    df_activation = df_events[df_events['event_name'].isin(activation_events)].copy()

    # Merge with users to get the creation date
    df_merged = pd.merge(df_users[['user_id', 'created_at']], df_activation[['user_id', 'event_ts']], on='user_id', how='left')

    # Calculate time difference between event and user creation
    df_merged['days_to_activate'] = (df_merged['event_ts'] - df_merged['created_at']).dt.days

    # Check if activation happened within the N-day window
    df_merged['activated'] = (df_merged['days_to_activate'] >= 0) & (df_merged['days_to_activate'] <= n)

    # Get the final result at user granularity
    result = df_merged.groupby('user_id')['activated'].any().reset_index()
    result.rename(columns={'activated': f'activated_within_{n}_days'}, inplace=True)

    # Ensure all users from the original df_users are included
    final_result = pd.merge(df_users[['user_id']], result, on='user_id', how='left')
    final_result[f'activated_within_{n}_days'] = final_result[f'activated_within_{n}_days'].fillna(False)

    return final_result

# --- Task 5: Unit Test 
def test_duplicate_event_ids():
    """Pytest-style test to check for duplicate event_id handling."""
    test_events_data = {
        'event_id': ['a', 'b', 'a'],
        'user_id': [1, 2, 1],
        'session_id': ['s1', 's2', 's1'],
        'event_ts': pd.to_datetime(['2025-01-01', '2025-01-02', '2025-01-01']),
        'event_name': ['page_view', 'purchase', 'page_view'],
        'event_params': ['{}', '{}', '{}']
    }
    df_test_events = pd.DataFrame(test_events_data)
    
    df_cleaned_events = clean_events(df_test_events)
    
    assert df_cleaned_events['event_id'].is_unique, "Duplicate event_ids were not removed"
    assert len(df_cleaned_events) == 2, "DataFrame should have 2 rows after deduplication"
    print("test_duplicate_event_ids PASSED")


# --- Main Execution Block
if __name__ == "__main__":
    df_users, df_orders, df_events = load_data(data_path="./data")
    
    # Run cleaning
    df_users_clean = clean_users(df_users)
    df_orders_paid = clean_orders(df_orders)
    df_events_clean = clean_events(df_events)

    # --- Task 3: Join & Metrics

    # a. first_seen_date
    first_seen = df_users[['user_id', 'created_at']].rename(columns={'created_at': 'first_seen_date'})

    # b. country is already in df_users_clean

    # c. signup_flag
    signup_users = df_events_clean[df_events_clean['event_name'] == 'signup']['user_id'].unique()
    df_users_clean['signup_flag'] = df_users_clean['user_id'].isin(signup_users)

    # d. paid_orders & e. lifetime_value_usd
    ltv = df_orders_paid.groupby('user_id').agg(
        paid_orders=('order_id', 'nunique'),
        lifetime_value_usd=('total_usd', 'sum')
    ).reset_index()

    # Join all metrics together
    df_final = pd.merge(df_users_clean, first_seen, on='user_id', how='left')
    df_final = pd.merge(df_final, ltv, on='user_id', how='left')

    # Fill NaNs for users with no orders
    df_final[['paid_orders', 'lifetime_value_usd']] = df_final[['paid_orders', 'lifetime_value_usd']].fillna(0)
    
    # Select and reorder final columns as requested
    df_final = df_final[['user_id', 'first_seen_date', 'country', 'signup_flag', 'paid_orders', 'lifetime_value_usd']]

    print("--- Final User-Granularity DataFrame ---")
    print(df_final.head(10))
    print("\n" + "="*40 + "\n")

    # --- Execute and Display Task 4 Function
    activation_df = activation_within_n_days(df_events_clean, df_users_clean, n=7)
    print("--- User Activation DataFrame ---")
    print(activation_df.head(10))
    print("\n" + "="*40 + "\n")

    # --- Execute Task 5 Test
    print("--- Running Simple Unit Test ---")
    test_duplicate_event_ids()