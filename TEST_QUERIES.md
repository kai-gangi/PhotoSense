# PhotoSense Test Queries
Comprehensive test queries to validate all chat tools and features.

## 1. Count Photos Tool
**Tool:** `count_photos`

**Test Queries:**
- "How many photos do I have?"
- "Count my photos"
- "What's my total photo count?"
- "Tell me the number of photos in my library"

**Expected:** Returns total count of photos in library

---

## 2. Search by Specific Date
**Tool:** `search_photos_by_date`

**Test Queries:**
- "Show me photos from May 5th 2023"
- "Find photos taken on 2023-07-14"
- "Photos from January 1st 2024"
- "What did I photograph on 2022-12-25?"

**Expected:** Returns photos from that exact date (24-hour period)

---

## 3. Search by Date Range
**Tool:** `search_photos_by_date_range`

**Test Queries:**
- "Show me photos from January to March 2023"
- "Find photos between 2023-06-01 and 2023-08-31"
- "Photos from summer 2023" (Claude should interpret as June-August)
- "Show me all photos from the first quarter of 2024"

**Expected:** Returns all photos within the date range

---

## 4. Search by Relative Time
**Tool:** `search_photos_by_relative_time`

**Test Queries:**
- "Show me photos from last week"
- "Find photos from the past 30 days"
- "Photos from yesterday"
- "Show me last month's photos"
- "Find photos from the past year"
- "Photos from the last 2 weeks"

**Expected:** Returns photos from calculated relative time period

---

## 5. Search by Year/Month
**Tool:** `search_photos_by_year`

**Test Queries:**
- "Show me photos from 2023"
- "Find all my 2022 photos"
- "Photos from December 2023"
- "Show me photos from July 2024"
- "All photos from 2020"

**Expected:** Returns all photos from specified year or year-month

---

## 6. Search by GPS Coordinates
**Tool:** `search_photos_by_location`

**Test Queries:**
- "Find photos near 48.8566, 2.3522" (Paris coordinates)
- "Photos taken at latitude 40.7128, longitude -74.0060" (NYC)
- "Show me photos within 50km of 35.6762, 139.6503" (Tokyo)

**Expected:** Returns photos within radius of coordinates

---

## 7. Search by City Name
**Tool:** `search_photos_by_city`

**Test Queries:**
- "Show me photos from Paris"
- "Find my Tokyo vacation photos"
- "Photos taken in New York"
- "Show me pictures from London"
- "Find photos from San Francisco"
- "Beach photos" (should match location-tagged beach photos)
- "Mountain photos" (should match mountain-tagged photos)

**Expected:** Returns photos near that city (geocoded + radius search)

---

## Combined/Complex Queries
Test Claude's ability to handle multi-step reasoning:

**Test Queries:**
- "How many photos do I have from 2023?" (count + year filter)
- "Show me photos from Paris last year" (city + relative time)
- "Find all photos from July and count them" (month search + count)
- "Delete all photos from yesterday" (relative time + delete action)
- "Create an album called 'Summer 2023' with photos from June to August 2023"

---

## Action Tests (After Search)

### View Photos
After any search returns results, click **"View All"** button
**Expected:** Opens PhotoViewerScreen with all matching photos

### Delete Photos
After any search returns results, click **"Delete All"** button
**Expected:** 
- Shows deletion animation
- Photos removed from library
- Message updated to show deletion

### Create Album
After any search returns results, click **"Create Album"** button
**Expected:** 
- Prompts for album name
- Creates new Photos album with selected photos
- Shows success message

---

## Edge Cases to Test

### Empty Results
- "Show me photos from year 3000"
- "Find photos from Antarctica" (assuming no photos there)
**Expected:** "Found 0 photos..." message

### Invalid Input
- "Show me photos from tomorrow" (future date)
- "Photos from invalid-date"
**Expected:** Graceful error message

### Ambiguous Queries
- "Photos from Paris" (could be Paris, France or Paris, Texas)
**Expected:** Claude should ask for clarification or assume most common

---

## Quick Test Script
Copy and paste these queries one at a time in the Chat tab:

```
1. How many photos do I have?
2. Show me photos from 2023
3. Find photos from last week
4. Show me photos from July 2024
5. Photos from Paris
6. Find beach photos
7. Show me photos from the past 30 days
8. Photos from December 2020
9. Find photos from 2023-07-14
10. Show me photos from summer 2023
```

---

## Expected Test Dataset Results
Based on the Picsum download script:

- **Total photos:** ~400-500
- **Time range:** 2020-2024 (distributed)
- **Locations:** Paris, Tokyo, NYC, London, Beach, Mountains
- **Duplicates:** ~30 photos (10 groups of 3)
- **Screenshots:** ~15 photos

### Sample Expected Results:
- "Photos from 2023" → ~80-100 photos
- "Photos from Paris" → 10 photos
- "Photos from last week" → 0 photos (test data is old)
- "Beach photos" → 15 photos
- "Count my photos" → 400-500 total

---

## Testing Checklist

- [ ] All 7 tools respond correctly
- [ ] Photo thumbnails load in results
- [ ] "View All" button opens PhotoViewerScreen
- [ ] PhotoViewerScreen shows all matched photos
- [ ] "Delete All" button works with animation
- [ ] "Create Album" button prompts and creates album
- [ ] Error messages display for invalid queries
- [ ] Empty results handled gracefully
- [ ] Streaming responses work smoothly
- [ ] Chat history persists between queries
