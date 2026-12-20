
import mysql.connector
import pandas as pd

db_config = {
'host': 'localhost',
'port': 3306,
'user': 'root',
'password': 'Demon123',
'auth_plugin': 'mysql_native_password',
'database': 'olist_ecommerce'
}

csv_file_path = 'C:\\Users\\Injamam\\OneDrive\\Desktop\\Projects\\Ecommerce_Data_Analysis_\\data\\rawolist_geolocation_dataset.csv'  
chunk_size = 5000
con = None
try:
    con = mysql.connector.connect(**db_config)
    cursor = con.cursor()
    print("Database Connection Successfully Established")
   
    for chunk in pd.read_csv(csv_file_path, chunksize=chunk_size):
    
        chunk = chunk.where(pd.notnull(chunk), None)
    
        records = [tuple(x) for x in chunk.to_numpy()]
   
    insert_query = """
    INSERT IGNORE INTO stg_geolocation (
    geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, geolocation_city, geolocation_state
    ) VALUES (%s, %s, %s, %s, %s)
    """
    cursor.executemany(insert_query, records)
    con.commit()
    print(f"{len(records)} Records Inserted Successfully into stg_geolocation Table")
except mysql.connector.Error as err:
    print(f"err: {err}")
finally:
    if con and con.is_connected():
        cursor.close()
        con.close()
        print("Database Connection Closed")