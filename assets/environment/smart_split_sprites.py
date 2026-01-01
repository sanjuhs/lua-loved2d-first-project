#!/usr/bin/env python3
"""
Smart Sprite Splitter v2 - Extracts sprites with CLEAN boundaries
Only keeps pixels that belong to the actual sprite, everything else is transparent.

This fixes the issue where rectangular crops include bits of neighboring sprites.

Requirements:
    pip install pillow numpy scipy

Usage:
    python smart_split_sprites.py
"""

import os
import numpy as np
from PIL import Image
from scipy import ndimage

def ensure_dir(path):
    """Create directory if it doesn't exist"""
    if not os.path.exists(path):
        os.makedirs(path)
        print(f"  Created directory: {path}")

def remove_dir_contents(path):
    """Remove all contents of a directory"""
    if os.path.exists(path):
        import shutil
        shutil.rmtree(path)
        print(f"  Removed: {path}")

def get_alpha_mask(img, threshold=10):
    """Get binary mask of non-transparent pixels."""
    if img.mode != 'RGBA':
        img = img.convert('RGBA')
    alpha = np.array(img)[:, :, 3]
    return alpha > threshold

def find_connected_components(mask, min_size=100):
    """Find all connected components (separate sprites) in the mask."""
    labeled, num_features = ndimage.label(mask)
    component_sizes = ndimage.sum(mask, labeled, range(1, num_features + 1))
    
    valid_components = []
    for i, size in enumerate(component_sizes, start=1):
        if size >= min_size:
            valid_components.append(i)
    
    return labeled, valid_components

def extract_sprite_clean(img, labeled, component_id, padding=5):
    """
    Extract a single sprite with CLEAN boundaries.
    
    Only keeps pixels that belong to this specific component.
    All other pixels become fully transparent.
    """
    img_array = np.array(img)
    
    # Create mask for ONLY this component
    component_mask = labeled == component_id
    
    # Find bounding box of this component
    rows = np.any(component_mask, axis=1)
    cols = np.any(component_mask, axis=0)
    
    if not rows.any() or not cols.any():
        return None
    
    rmin, rmax = np.where(rows)[0][[0, -1]]
    cmin, cmax = np.where(cols)[0][[0, -1]]
    
    # Add padding
    rmin = max(0, rmin - padding)
    rmax = min(img_array.shape[0], rmax + padding + 1)
    cmin = max(0, cmin - padding)
    cmax = min(img_array.shape[1], cmax + padding + 1)
    
    # Create output image with transparent background
    crop_height = rmax - rmin
    crop_width = cmax - cmin
    output = np.zeros((crop_height, crop_width, 4), dtype=np.uint8)
    
    # Get the cropped region from original
    cropped_original = img_array[rmin:rmax, cmin:cmax]
    cropped_mask = component_mask[rmin:rmax, cmin:cmax]
    
    # ONLY copy pixels that belong to this component
    # This is the key fix - we mask out pixels from other sprites
    output[cropped_mask] = cropped_original[cropped_mask]
    
    # For anti-aliasing: also include semi-transparent edge pixels
    # that are adjacent to the component
    alpha_crop = img_array[rmin:rmax, cmin:cmax, 3]
    
    # Dilate the mask slightly to catch anti-aliased edges
    dilated_mask = ndimage.binary_dilation(cropped_mask, iterations=2)
    
    # Include pixels that are in the dilated area AND have some alpha
    edge_pixels = dilated_mask & ~cropped_mask & (alpha_crop > 5)
    output[edge_pixels] = cropped_original[edge_pixels]
    
    return Image.fromarray(output)

def split_sprite_sheet(input_path, output_dir, prefix, min_size=500, padding=8):
    """Split a sprite sheet into individual sprites with clean boundaries."""
    print(f"\nProcessing: {input_path}")
    
    img = Image.open(input_path).convert('RGBA')
    width, height = img.size
    print(f"  Image size: {width}x{height}")
    
    mask = get_alpha_mask(img, threshold=15)
    print(f"  Non-transparent pixels: {np.sum(mask):,}")
    
    labeled, valid_components = find_connected_components(mask, min_size=min_size)
    print(f"  Found {len(valid_components)} sprites")
    
    # Clean output directory
    remove_dir_contents(output_dir)
    ensure_dir(output_dir)
    
    sprites = []
    for i, comp_id in enumerate(valid_components, start=1):
        sprite = extract_sprite_clean(img, labeled, comp_id, padding=padding)
        if sprite is not None:
            output_path = os.path.join(output_dir, f"{prefix}_{i}.png")
            sprite.save(output_path, "PNG")
            w, h = sprite.size
            sprites.append((output_path, w, h))
            print(f"    ✓ {prefix}_{i}.png ({w}x{h})")
    
    return sprites

def cleanup_old_files():
    """Remove old manually split folders and files"""
    print("\n" + "=" * 60)
    print("Cleaning up old files...")
    print("=" * 60)
    
    old_dirs = [
        "grass",
        "trees", 
        "rocks",
        "grass_final",
        "trees_final",
        "rocks_final",
        "grass_auto",
        "trees_auto"
    ]
    
    old_files = [
        "split_sprites.py"
    ]
    
    for dir_name in old_dirs:
        if os.path.exists(dir_name):
            import shutil
            shutil.rmtree(dir_name)
            print(f"  Removed directory: {dir_name}/")
    
    for file_name in old_files:
        if os.path.exists(file_name):
            os.remove(file_name)
            print(f"  Removed file: {file_name}")
    
    print("  Cleanup complete!")

def main():
    print("=" * 60)
    print("Smart Sprite Splitter v2")
    print("Clean extraction - no artifacts from neighboring sprites!")
    print("=" * 60)
    
    script_dir = os.path.dirname(os.path.abspath(__file__))
    os.chdir(script_dir)
    
    # Clean up old files first
    cleanup_old_files()
    
    # Split sprites with clean boundaries
    print("\n" + "=" * 60)
    print("Extracting sprites with clean boundaries...")
    print("=" * 60)
    
    # Split grass
    grass_sprites = split_sprite_sheet(
        "grass.png",
        "grass",
        "grass",
        min_size=3000,
        padding=8
    )
    
    # Split trees/rocks
    tree_sprites = split_sprite_sheet(
        "trees.png",
        "objects",
        "object",
        min_size=10000,
        padding=10
    )
    
    # Organize: separate trees and rocks
    print("\n" + "=" * 60)
    print("Organizing extracted sprites...")
    print("=" * 60)
    
    ensure_dir("trees")
    ensure_dir("rocks")
    
    # The third object is usually the rock (smaller/lower)
    # Trees are the larger objects
    import shutil
    
    tree_count = 0
    rock_count = 0
    
    for path, w, h in tree_sprites:
        filename = os.path.basename(path)
        # Rocks are typically wider than tall, trees are taller
        if h < w * 0.7:  # Rock-like proportions
            rock_count += 1
            new_path = f"rocks/rock_{rock_count}.png"
            shutil.copy(path, new_path)
            print(f"  {filename} -> rocks/rock_{rock_count}.png (rock)")
        else:
            tree_count += 1
            new_path = f"trees/tree_{tree_count}.png"
            shutil.copy(path, new_path)
            print(f"  {filename} -> trees/tree_{tree_count}.png (tree)")
    
    # Clean up temporary objects folder
    remove_dir_contents("objects")
    
    # Summary
    print("\n" + "=" * 60)
    print("EXTRACTION COMPLETE!")
    print("=" * 60)
    print(f"\n📁 grass/")
    print(f"   └── {len(grass_sprites)} grass patches")
    print(f"\n📁 trees/")
    print(f"   └── {tree_count} trees")
    print(f"\n📁 rocks/")
    print(f"   └── {rock_count} rocks")
    print("\n✨ All sprites extracted with CLEAN boundaries!")
    print("   No artifacts from neighboring sprites.")
    print("=" * 60)

if __name__ == "__main__":
    main()
