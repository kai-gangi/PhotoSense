#
# Purpose: Download test photos with proper EXIF creation dates
# Usage: python3 download_picsum_photos_with_exif.py
# Requirements: pip3 install requests pillow piexif

import os
import requests
import time
from datetime import datetime, timedelta
import random
from PIL import Image
import piexif
from io import BytesIO

OUTPUT_DIR = os.path.expanduser("~/Desktop/PhotoSenseTestPhotos")
os.makedirs(OUTPUT_DIR, exist_ok=True)

def add_exif_date(image_bytes, date):
    """Add EXIF creation date to image"""
    try:
        # Format date for EXIF (YYYY:MM:DD HH:MM:SS)
        date_str = date.strftime("%Y:%m:%d %H:%M:%S")
        
        # Create EXIF data
        exif_dict = {
            "0th": {},
            "Exif": {
                piexif.ExifIFD.DateTimeOriginal: date_str.encode(),
                piexif.ExifIFD.DateTimeDigitized: date_str.encode(),
            }
        }
        
        # Add to image
        img = Image.open(BytesIO(image_bytes))
        exif_bytes = piexif.dump(exif_dict)
        
        return img, exif_bytes
    except Exception as e:
        print(f"  ⚠️ EXIF warning: {e}")
        return Image.open(BytesIO(image_bytes)), None

def download_photo(seed, filename, date=None):
    """Download photo from Picsum with EXIF metadata"""
    try:
        url = f"https://picsum.photos/seed/{seed}/1200/1600"
        response = requests.get(url, timeout=15)
        
        if response.status_code == 200:
            filepath = os.path.join(OUTPUT_DIR, filename)
            
            if date:
                # Add EXIF date
                img, exif_bytes = add_exif_date(response.content, date)
                
                # Save with EXIF
                if exif_bytes:
                    img.save(filepath, 'JPEG', quality=95, exif=exif_bytes)
                else:
                    img.save(filepath, 'JPEG', quality=95)
                
                # Also set file timestamp as backup
                timestamp = date.timestamp()
                os.utime(filepath, (timestamp, timestamp))
            else:
                with open(filepath, 'wb') as f:
                    f.write(response.content)
            
            print(f"✓ {filename}")
            return True
    except Exception as e:
        print(f"✗ {filename}: {e}")
    
    return False

def main():
    print("📸 Downloading photos with EXIF metadata from Picsum...")
    print(f"📂 Output: {OUTPUT_DIR}\n")
    
    total_photos = 0
    
    # 1. Time-distributed photos (2020-2024)
    print("📅 Phase 1: Time-distributed photos (2020-2024)...")
    base_date = datetime(2020, 1, 1, 12, 0, 0)
    
    for year in range(5):  # 2020-2024
        for month in range(1, 13):  # All 12 months
            num_photos = random.randint(5, 10)
            
            for day in range(num_photos):
                date = base_date + timedelta(days=year*365 + month*30 + day*2)
                filename = f"photo_{date.strftime('%Y_%m_%d')}_{total_photos:04d}.jpg"
                seed = f"photosense{total_photos}"
                
                if download_photo(seed, filename, date):
                    total_photos += 1
                
                time.sleep(0.2)
    
    # 2. Location-themed photos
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
    
    # 3. Duplicates
    print("\n📋 Phase 3: Creating duplicates...")
    for i in range(10):
        same_seed = f"duplicate{i}"
        date = datetime(2024, 1, 1, 12, 0)
        
        for copy in range(3):
            filename = f"dup_group{i}_copy{copy}.jpg"
            
            if download_photo(same_seed, filename, date):
                total_photos += 1
            
            time.sleep(0.2)
    
    # 4. Screenshots
    print("\n📱 Phase 4: Screenshot-like images...")
    for i in range(15):
        try:
            url = f"https://picsum.photos/seed/screenshot{i}/1170/2532"
            response = requests.get(url, timeout=15)
            
            if response.status_code == 200:
                filename = f"screenshot_{i+1:02d}.png"
                filepath = os.path.join(OUTPUT_DIR, filename)
                
                # PNG doesn't support EXIF, just use file timestamp
                with open(filepath, 'wb') as f:
                    f.write(response.content)
                
                timestamp = datetime.now().timestamp()
                os.utime(filepath, (timestamp, timestamp))
                
                print(f"✓ {filename}")
                total_photos += 1
            
            time.sleep(0.2)
        except Exception as e:
            print(f"✗ screenshot_{i+1:02d}.png: {e}")
    
    print(f"\n✅ Downloaded {total_photos} photos with EXIF dates!")
    print(f"📂 Location: {OUTPUT_DIR}")
    print("\n📤 Import to simulator:")
    print(f"  ./Scripts/import_photos_with_metadata.sh")
    
    os.system(f"open '{OUTPUT_DIR}'")

if __name__ == "__main__":
    main()
