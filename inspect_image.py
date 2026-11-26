
from PIL import Image

image_path = "assets/images/hysem_energy_illustration.png"

image = Image.open(image_path).convert("RGBA")

# Crop the outer margins
cropped = image.crop((50, 25, 802, 497))

# Save as a new image
cropped.save("assets/images/hysem_energy_illustration_cropped.png")

print("Cropped image created successfully!")
print("New size:", cropped.size)
