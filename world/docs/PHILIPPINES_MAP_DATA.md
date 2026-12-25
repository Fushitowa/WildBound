# Philippines world map data

`philippines_country.json` stores a simplified country-scale outline in WGS84 longitude and latitude, plus major city coordinates. The outline is generalized geographic data, suitable for the playable overview map and region placement; it is not Google Maps imagery or street-level survey geometry.

## Projection and scale

The world builder projects longitude and latitude into the Godot X/Z plane around 122.5°E, 12.0°N. Longitude is adjusted for latitude, and one degree is represented by 86 world units. This preserves the archipelago's relative north-south and east-west placement while keeping the country playable in one scene.

## Sources

- Country coastline geometry: Natural Earth 1:50m country boundary data, exposed in the `countriesgeojson` Philippines feature. Natural Earth vector data is public domain: <https://www.naturalearthdata.com/downloads/50m-cultural-vectors/50m-admin-0-countries/>
- Major place locations: approximate point coordinates used for Manila, Baguio, Laoag, Legazpi, Puerto Princesa, Cebu City, Tacloban, Davao City, Cagayan de Oro, Zamboanga City, and General Santos.
- A higher detail Philippine administrative boundary collection is maintained by `faeldon/philippines-json-maps`; its README describes the NAMRIA/PSA/OCHA COD-AB source and CC BY-IGO boundary terms: <https://github.com/faeldon/philippines-json-maps>.

The country-scale outline is generalized, so small islands and detailed coast features are not all represented. Do not use this blockout for navigation, measurement, or real-world safety decisions.
