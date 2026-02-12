import os
import shutil
import json

# Source directory
src_dir = "/Users/najongseong/git_repository/app_test/GoStop/temp_hanafuda_assets/assets/tiles"
# Destination directory
dest_base_dir = "/Users/najongseong/git_repository/app_test/GoStop/GoStop/Assets.xcassets"

# Mapping from English (file prefix) to Month number
month_map = {
    "Pine": 1,
    "Plum": 2,
    "Cherry": 3,
    "Wisteria": 4,
    "Iris": 5,
    "Peony": 6,
    "Clover": 7,
    "Grass": 8,
    "Chrysanthemum": 9,
    "Maple": 10,
    "Paulownia": 11,
    "Willow": 12
}

def create_imageset(name, src_path):
    imageset_dir = os.path.join(dest_base_dir, f"{name}.imageset")
    if not os.path.exists(imageset_dir):
        os.makedirs(imageset_dir)
    
    # Copy file
    dest_filename = f"{name}.jpeg"
    shutil.copy(src_path, os.path.join(imageset_dir, dest_filename))
    
    # Create Contents.json
    contents = {
        "images": [
            {
                "filename": dest_filename,
                "idiom": "universal",
                "scale": "1x"
            },
            {
                "idiom": "universal",
                "scale": "2x"
            },
            {
                "idiom": "universal",
                "scale": "3x"
            }
        ],
        "info": {
            "author": "xcode",
            "version": 1
        }
    }
    
    with open(os.path.join(imageset_dir, "Contents.json"), "w") as f:
        json.dump(contents, f, indent=2)

# Iterate over files
for filename in os.listdir(src_dir):
    if not filename.endswith(".jpeg") and not filename.endswith(".jpg"):
        continue
    
    # Parse filename (e.g., Pine0.jpeg)
    name_part = filename.replace(".jpeg", "").replace(".jpg", "")
    
    # Find month prefix
    month_num = 0
    month_prefix = ""
    for prefix, num in month_map.items():
        if name_part.startswith(prefix):
            month_num = num
            month_prefix = prefix
            break
            
    if month_num == 0:
        continue
        
    # Get index (last character usually)
    try:
        idx = int(name_part.replace(month_prefix, ""))
        # Map 0-3 to 1-4 for our usage (or keep 0-3, but let's use 1-4 for consistency)
        new_name = f"Month{month_num}_{idx + 1}"
        create_imageset(new_name, os.path.join(src_dir, filename))
        print(f"Processed {filename} -> {new_name}")
    except ValueError:
        print(f"Skipping {filename}")

# Also handle the back card
if os.path.exists(os.path.join(src_dir, "back.jpeg")):
     create_imageset("CardBackGeneric", os.path.join(src_dir, "back.jpeg"))
     print("Processed back.jpeg -> CardBackGeneric")

