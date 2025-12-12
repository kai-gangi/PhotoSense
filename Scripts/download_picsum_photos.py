#
# Purpose: Download test photos from Picsum (unlimited, free)
# Usage: python3 download_picsum_photos.py
# Requirements: pip3 install requests

import os
import requests
import time
from datetime import datetime, timedelta
import random

OUTPUT_DIR = os.path.expanduser("~/Desktop/PhotoSenseTestPhotos")
os.makedirs(OUTPUT_DIR, exist_ok=True)

def download_photo(seed, filename, date=None):
    """Download photo from Picsum with specific seed for consistency"""
    try:
        # Use seed for reproducible random images
        url = f"https://picsum.photos/seed/{seed}/1200/1600"
        response = requests.get(url, timeout=15)
        
        if response.status_code == 200:
            filepath = os.path.join(OUTPUT_DIR, filename)
            
            with open(filepath, 'wb') as f:
                f.write(response.content)
            
            # Set file creation date
            if date:
                timestamp = date.timestamp()
                os.utime(filepath, (timestamp, timestamp))
            
            print(f"✓ {filename}")
            return True
    except Exception as e:
        print(f"✗ {filename}: {e}")
    
    return False

def main():
    print("📸 Downloading photos from Picsum (Lorem Picsum)...")
    print(f"📂 Output: {OUTPUT_DIR}\n")
    
    total_photos = 0
    
    # 1. Time-distributed photos (2020-2024)
    print("📅 Phase 1: Time-distributed photos (2020-2024)...")
    base_date = datetime(2020, 1, 1)
    
    for year in range(5):  # 2020-2024
        for month in range(1, 13):  # All 12 months
            # Random 5-10 photos per month
            num_photos = random.randint(5, 10)
            
            for day in range(num_photos):
                date = base_date + timedelta(days=year*365 + month*30 + day*2)
                filename = f"photo_{date.strftime('%Y_%m_%d')}_{total_photos:04d}.jpg"
                seed = f"photosense{total_photos}"
                
                if download_photo(seed, filename, date):
                    total_photos += 1
                
                time.sleep(0.2)  # Be nice to the API
    
    # 2. Location-themed photos (different seeds for variety)
    print("\n📍 Phase 2: Location-themed photos...")
    locations = [
        ("paris", "2023-07-14", 10),
        ("tokyo", "2023-08-20", 10),
        ("newyork", "2023-09-10", 10),
        ("london", "2023-10-05", 10),
        ("beach", "2024-06-15", 15),
        ("mountains", "2024-07-20", 15),
    ]
    
    for location, date_str, count in locations:
        date = datetime.strptime(date_str, "%Y-%m-%d")
        
        for i in range(count):
            filename = f"{location}_{i+1:02d}.jpg"
            seed = f"{location}{i}"
            
            if download_photo(seed, filename, date):
                total_photos += 1
            
            time.sleep(0.2)
    
    # 3. Create duplicates (same seed = same image)
    print("\n📋 Phase 3: Creating duplicates...")
    for i in range(10):
        same_seed = f"duplicate{i}"
        date = datetime(2024, 1, 1, 12, 0)
        
        # Download same image 3 times
        for copy in range(3):
            filename = f"dup_group{i}_copy{copy}.jpg"
            
            if download_photo(same_seed, filename, date):
                total_photos += 1
            
            time.sleep(0.2)
    
    # 4. Screenshots (portrait orientation)
    print("\n📱 Phase 4: Screenshot-like images...")
    for i in range(15):
        # Use portrait orientation (1170x2532 iPhone dimensions)
        try:
            url = f"https://picsum.photos/seed/screenshot{i}/1170/2532"
            response = requests.get(url, timeout=15)
            
            if response.status_code == 200:
                filename = f"screenshot_{i+1:02d}.png"
                filepath = os.path.join(OUTPUT_DIR, filename)
                
                with open(filepath, 'wb') as f:
                    f.write(response.content)
                
                # Set recent date
                timestamp = datetime.now().timestamp()
                os.utime(filepath, (timestamp, timestamp))
                
                print(f"✓ {filename}")
                total_photos += 1
            
            time.sleep(0.2)
        except Exception as e:
            print(f"✗ screenshot_{i+1:02d}.png: {e}")
    
    # 5. Different orientations
    print("\n📐 Phase 5: Mixed orientations...")
    for i in range(10):
        # Landscape
        try:
            url = f"https://picsum.photos/seed/landscape{i}/1600/1200"
            response = requests.get(url, timeout=15)
            
            if response.status_code == 200:
                filename = f"landscape_{i+1:02d}.jpg"
                filepath = os.path.join(OUTPUT_DIR, filename)
                
                with open(filepath, 'wb') as f:
                    f.write(response.content)
                
                date = datetime.now() - timedelta(days=random.randint(0, 100))
                timestamp = date.timestamp()
                os.utime(filepath, (timestamp, timestamp))
                
                print(f"✓ {filename}")
                total_photos += 1
            
            time.sleep(0.2)
        except Exception as e:
            print(f"✗ landscape_{i+1:02d}.jpg: {e}")
    
    print(f"\n✅ Downloaded {total_photos} photos!")
    print(f"📂 Location: {OUTPUT_DIR}")
    print("\n📤 Next steps:")
    print("  1. Open iOS Simulator")
    print(f"  2. Drag '{OUTPUT_DIR}' folder onto simulator window")
    print(f"  3. Or run: xcrun simctl addmedia booted '{OUTPUT_DIR}'/*.jpg")
    print(f"  4. Or run: xcrun simctl addmedia booted '{OUTPUT_DIR}'/*.png")
    
    # Open the folder
    os.system(f"open '{OUTPUT_DIR}'")

if __name__ == "__main__":
    main()
