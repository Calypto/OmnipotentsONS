#!/bin/sh
# Makes the Link Goliath accent textures. Needs ImageMagick 7. Run it from this folder, then run build_goliath_tex.bat.
#
# LinkGoliathAccentMask.mvg  the accent shapes, in pixels of the Goliath's 1024x1024 skin (TankNoColor).
#                            Hull, cannon and gunner gun share that skin. White glows, it ends up in the alpha.
# LinkEnergy.png             gray 128x128 tile, the energy pattern of UT2004Weapons.NewWeaps.LinkPowerGreen
#
# UT's TGA import always reads rows bottom-up, hence -flip -orient BottomLeft. Top-down files come out upside down.
set -e
magick -size 4096x4096 xc:black -draw @LinkGoliathAccentMask.mvg -filter box -resize 1024x1024 -colorspace gray -depth 8 mask.png
magick -size 1024x1024 xc:white mask.png -alpha off -compose CopyOpacity -composite -type TrueColorAlpha -flip -orient BottomLeft -compress none LinkGoliathAccentMask.tga
rm mask.png

# Same colors as LinkColors in LinkGoliathOmni.uc: 0, 1, 2 and 3+ linkers
i=0
for c in "40 255 40" "175 255 25" "245 240 25" "255 185 20"; do
	set -- $c
	magick LinkEnergy.png \
		\( -clone 0 -fx "($1/255)*(0.88+0.12*u)+0.5*u^2" \) \
		\( -clone 0 -fx "($2/255)*(0.88+0.12*u)+0.5*u^2" \) \
		\( -clone 0 -fx "($3/255)*(0.88+0.12*u)+0.5*u^2" \) \
		-delete 0 -set colorspace sRGB -combine -alpha off -type TrueColor -flip -orient BottomLeft -compress none LinkGoliathGlow$i.tga
	i=$((i+1))
done
