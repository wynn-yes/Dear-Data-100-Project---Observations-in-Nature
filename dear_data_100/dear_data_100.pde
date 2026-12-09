// dear data 100 project - observations in nature

// make lists for observation and filter button classes
ArrayList<Observation> observations = new ArrayList<Observation>();
ArrayList<FilterButton> filterButtons = new ArrayList<FilterButton>();

// set the title settings
String title = "Observations\nin Nature";
int titleSize = 22;

// create variables needed for mouse interactions
String selectedType = "all", selectedPlace = "all";
Observation hoveredObservation = null;

// create variables needed for observation placement
float totalScale, placementGap = 54.0;
float centerX, centerY;

// track whether observations have been placed and whether the first rendered frame has been saved
boolean observationsPlaced = false;
boolean savedFirstRender = false;

// set the colours to variables for a fixed colour palette
color white = color(250, 241, 226);
color black = color(90, 72, 66);
color streetColour = color(117, 109, 153);
color flatColour = color(212, 100, 72);
color parkColour = color(75, 138, 77);
color homeColour = color(215, 163, 31);

// make list for type names and place names
StringList types, places;

// make a list for the type icons, using a hashmap for efficiency
HashMap<String, PShape> icons = new HashMap<String, PShape>();
PShape cloud;

// create variables needed for fonts
PFont cursive, serif, sansSerif, sansSerifItalic;

// setup function which runs at the start of the sketch
public void setup() {
  // setting the window title, removing the new line break
  surface.setTitle(title.replace("\n", " "));
  
  // set the window size to fullscreen and calculate the center points
  fullScreen();
  centerX = width / 2.0;
  centerY = (height - 82) / 2.0;

  // set the fonts
  cursive = createFont("PlaywriteBEVLG-Regular.ttf", titleSize);
  serif = createFont("RobotoSlab-SemiBold.ttf", 13);
  sansSerif = createFont("RobotoMono-Regular.ttf", 12);
  sansSerifItalic = createFont("RobotoMono-Italic.ttf", 12);

  // set the type names
  types = new StringList(new String[] {
    "atmosphere",
    "birds",
    "greenery",
    "insects",
    "trees & leaves",
    "mammals",
    "plants"
  });
  
  // set the place names
  places = new StringList(new String[] {
    "street",
    "flat",
    "park",
    "home"
  });
  
  // set the file names for the icons
  String[] iconFiles = {
    "atmosphere_icon.svg",
    "bird_icon.svg",
    "greenery_icon.svg",
    "insect_icon.svg",
    "leaf_icon.svg",
    "mammal_icon.svg",
    "plant_icon.svg"
  };
  
  // fill the icons hashmap with every icon, pairing the names with the file names
  for (int i = 0; i < types.size(); i++) icons.put(types.get(i), loadShape(iconFiles[i]));
  
  // load the cloud svg
  cloud = loadShape("cloud.svg");

  // fill the observations array with each observation from data.csv and calculate the total scale weight
  for (TableRow row : loadTable("data.csv", "header").rows()) {
    observations.add(new Observation(
      row.getInt("id"),
      row.getString("date"),
      row.getString("time"),
      row.getString("type"),
      row.getString("place"),
      row.getInt("scale"),
      row.getString("note")
    ));
    totalScale += pow(row.getInt("scale"), 2);
  }

  // defer placement until after the loading screen draws on the first frame
  observationsPlaced = false;
  savedFirstRender = false;
}

// drawing function which runs every frame
public void draw() {
  // show a loading screen first, then calculate sizes and positions
  if (!observationsPlaced) {
    drawLoadingScreen();
    placeObservations();
    observationsPlaced = true;
    return;
  }

  // clear the sketch
  background(white);
  hoveredObservation = null;

  // check which observation is being hovered over
  for (Observation observation : observations) {
    if (matchesFilter(observation) && observation.isHovered()) {
      hoveredObservation = observation;
    }
    // draw a line from the center to the observation
    observation.drawLine(matchesFilter(observation), observation == hoveredObservation);
  }
  
  // draw each observation after drawing the lines so they are displayed on top
  for (Observation observation : observations) {
    observation.display(matchesFilter(observation), observation == hoveredObservation);
  }

  // draw the title, filters, and observation card
  drawtitle();
  drawFilters();
  if (hoveredObservation != null) drawCard(hoveredObservation);

  // save an image once on the first frame after observations are drawn
  if (!savedFirstRender) {
    saveFrame("Observations in Nature.png");
    savedFirstRender = true;
  }
}

// function to draw a loading screen while observations are being placed
public void drawLoadingScreen() {
  background(white);
  fill(black);
  textFont(cursive);
  textSize(titleSize);
  textAlign(CENTER, CENTER);
  text("Loading...", centerX, centerY);
}

// helper tool to check if observation is included in the current filters
boolean matchesFilter(Observation observation) {
  return (selectedType.equals("all") || observation.type.equals(selectedType))
    && (selectedPlace.equals("all") || observation.place.equals(selectedPlace));
}

// function to set the best size and position for each observations so they take up as much space as possible without getting too close
public void placeObservations() {
  // find the total number of observations
  int n = observations.size();

  // calculate the usable height
  float usableHeight = height - 82;

  // get the size of the title
  textFont(cursive); textSize(titleSize);
  float titleRadiusX = textWidth(title) * 0.9;
  float titleRadiusY = titleSize * 2.7;

  // get the minimum scale factor
  float minSF = 1.0;
  // calculate the most optimistic scale factor
  float maxSF = sqrt((width * usableHeight - PI * titleRadiusX * titleRadiusY) / (totalScale * PI));
  // in case none of the tests work, use the minimum scale factor as a fallback
  float bestSF = minSF;
  
  // make a list of the best positions for each of the observations
  PVector[] bestPositions = new PVector[n];

  // use a binary search with 16 iterations to get as close as possible to the best scale factor
  for (int attempt = 0; attempt < 16; attempt++) {
    // test the scale factor between the minimum and maximum to see if the best scale factor is in the higher or lower half
    float testSF = (minSF + maxSF) * 0.5;
    
    // set the radius of each obervation using the test scale factor, minimum radius of 8
    for (Observation observation : observations) observation.radius = max(observation.scale * testSF, 8);

    // simulate placing the observations with this scale factor to check if it works
    if (simulatePlacement()) {
      // if the test worked, set the best as the test since it will be larger than the previous best
      bestSF = testSF;
      // if the test worked, that means the best scale factor is larger than the test, so use the test as the new minimum
      minSF = testSF;
      // take the coordinates from the simulated observation placements as the best positions, since we know they are valid
      for (int i = 0; i < n; i++) bestPositions[i] = new PVector(observations.get(i).x, observations.get(i).y);
    } else {
      // if the test did not work, that means the best scale factor is smaller than the test, so use the test as the new maximum
      maxSF = testSF;
    }
  }

  // after finding the best scale factor, set the final radius and coordinates of each observation
  for (int i = 0; i < n; i++) {
    Observation observation = observations.get(i);
    observation.radius = max(observation.scale * bestSF, 8);
    // if none of the tests worked, best positions wouldn't have been assigned
    if (bestPositions[i] != null) {
      observation.x = bestPositions[i].x;
      observation.y = bestPositions[i].y;
    }
  }
}

// helper tool which simulates placing every observation and returns if it would work or not
boolean simulatePlacement() {
  // set the seed so each simulation generates the exact same sequence of numbers
  randomSeed(0);
  
  // find the total number of observations
  int n = observations.size();

  // calculate the usable height
  float usableHeight = height - 82;

  // get the size of the title
  textFont(cursive); textSize(titleSize);
  float titleRadiusX = textWidth(title) * 0.9;
  float titleRadiusY = titleSize * 2.7;

  // section the usable space into a grid, giving some extra slots in case the title space removes too many
  int columns = max(1, ceil(sqrt((n + 6) * (width / usableHeight))));
  int rows = max(1, ceil((float)(n + 6) / columns));
  float cellWidth = width / (float)columns;
  float cellHeight = usableHeight / (float)rows;

  // remove cells that are on the title space
  ArrayList<PVector> cells = new ArrayList<PVector>();
  for (int row = 0; row < rows; row++) {
    for (int column = 0; column < columns; column++) {
      // find the center of the current grid cell, offset by the placement gap
      float cellX = placementGap + (column + 0.5) * cellWidth;
      float cellY = placementGap + (row + 0.5) * cellHeight;
      // keep the cell only if its center lies on or outside the title ellipse (plus gap)
      if (sq((cellX - centerX) / (titleRadiusX + placementGap)) + sq((cellY - centerY) / (titleRadiusY + placementGap)) >= 1.0) {
        cells.add(new PVector(cellX, cellY));
      }
    }
  }
  
  // find the total number of cells
  int m = cells.size();
  
  // place each observtaion in a cell with a random offset to make it look less rigid
  for (int i = 0; i < n; i++) {
    // map observation index i onto the available cells (or use index 0 if there is 1 or fewer cells)
    PVector point = cells.get(m > 1 ? constrain(round(map(i, 0, n - 1, 0, m - 1)), 0, m - 1) : 0);
    observations.get(i).x = point.x + random(-cellWidth * 0.2, cellWidth * 0.2);
    observations.get(i).y = point.y + random(-cellHeight * 0.2, cellHeight * 0.2);
  }

  // over 1000 iterations, repel the observations away from each other
  int steps = 1000;
  for (int s = 0; s < steps; s++) {
    // gradually grow the radius multiplier from 0.2 to 1.0 over the first 70% of steps so circles can untangle smoothly
    float growFactor = constrain(map(s, 0, steps * 0.7, 0.2, 1.0), 0.2, 1.0);

    // compare every pair of observations and push overlapping ones apart
    for (int i = 0; i < n; i++) {
      Observation a = observations.get(i);
      float aRadius = a.radius * growFactor;
      for (int j = i + 1; j < n; j++) {
        Observation b = observations.get(j);
        float bRadius = b.radius * growFactor;
        // get the vector and distance between observation a and observation b
        float dx = b.x - a.x, dy = b.y - a.y;
        float dist = sqrt(dx * dx + dy * dy);
        // minimum allowed center-to-center distance including both radii and the gap
        float minDist = aRadius + bRadius + placementGap;
        if (dist < minDist) {
          // pick a random direction if the two centers are practically on top of each other to avoid dividing by zero
          if (dist < 0.0001) {
            dx = random(-1, 1); dy = random(-1, 1);
            dist = sqrt(dx * dx + dy * dy);
          }
          // split the overlap push evenly between both observations along their normalized direction
          float push = (minDist - dist) * 0.5;
          float nx = dx / dist, ny = dy / dist;
          a.x -= nx * push; a.y -= ny * push;
          b.x += nx * push; b.y += ny * push;
        }
      }
    }

    // keep each observation outside the title ellipse and within the usable screen edges
    for (Observation observation : observations) {
      float radius = observation.radius * growFactor;
      // expand the title ellipse by the observation's current radius and placement gap
      float effRadiusX = titleRadiusX + radius + placementGap;
      float effRadiusY = titleRadiusY + radius + placementGap;
      float ellipseX = (observation.x - centerX) / effRadiusX;
      float ellipseY = (observation.y - centerY) / effRadiusY;
      float ellipseDist = sqrt(sq(ellipseX) + sq(ellipseY));
      // if inside the ellipse, push the observation outward onto its boundary
      if (ellipseDist < 1.0 && ellipseDist > 0.0001) {
        observation.x = centerX + (ellipseX / ellipseDist) * effRadiusX;
        observation.y = centerY + (ellipseY / ellipseDist) * effRadiusY;
      }
      // clamp inside the horizontal edges and above the bottom filter area
      observation.x = constrain(observation.x, placementGap + radius, width - placementGap - radius);
      observation.y = constrain(observation.y, placementGap + radius, usableHeight - placementGap - radius);
    }
  }

  // check if any observations are too close to each other or to the title
  for (int i = 0; i < n; i++) {
    Observation a = observations.get(i);
    for (int j = i + 1; j < n; j++) {
      Observation b = observations.get(j);
      // fail if any pair is still closer than allowed (with a 1.5px tolerance)
      if (a.radius + b.radius + placementGap - dist(a.x, a.y, b.x, b.y) >= 1.5) return false;
    }
    // fail if the observation sits too far inside the title clearance ellipse (with a small tolerance)
    float effRx = titleRadiusX + a.radius + placementGap, effRy = titleRadiusY + a.radius + placementGap;
    if (sqrt(sq((a.x - centerX) / effRx) + sq((a.y - centerY) / effRy)) < 0.98) return false;
  }
  return true;
}

// function to draw the title in the middle of the sketch
public void drawtitle() {
  textFont(cursive); textSize(titleSize);

  cloud.disableStyle();
  noStroke(); fill(white); shapeMode(CENTER);
  shape(cloud, centerX, centerY, textWidth(title) * 1.8, titleSize * 5.4);
  
  fill(black); textAlign(CENTER, CENTER);
  text(title, centerX, centerY);
}

// function to draw filters at the bottom of the sketch
public void drawFilters() {
  // clear filter buttons from last frame for performance
  filterButtons.clear();
  
  stroke(black, 36); strokeWeight(1);
  line(36, height - 82, width - 36, height - 82);

  // set the starting coordinates to draw the type filters
  float x = 36, y = height - 72, h = 26;
  
  // draw the initial label
  textSize(12); textFont(sansSerifItalic); fill(black, 160); textAlign(LEFT, CENTER);
  text("Type:", x, y + h / 2);
  x += 52;
  
  // draw each filter button for type
  for (String type : types) {
    float w = textWidth(type) + 35;
    drawFilterButton(x, y, w, h, type, selectedType.equals(type), color(black, 160));
    filterButtons.add(new FilterButton("type", type, x, y, w, h));
    x += w + 6;
  }

  // set the starting coordinates to draw the place filters
  x = 36; y = height - 38;
  
  // draw the initial label
  textSize(12); textFont(sansSerifItalic); fill(black, 160); textAlign(LEFT, CENTER);
  text("Place:", x, y + h / 2);
  x += 52;
  
  // draw each filter button for place
  for (String place : places) {
    float w = textWidth(place) + 33;
    int colour = getPlaceColour(place);
    drawFilterButton(x, y, w, h, place, selectedPlace.equals(place), colour);
    filterButtons.add(new FilterButton("place", place, x, y, w, h));
    x += w + 6;
  }
}

// function to draw a filter button
public void drawFilterButton(float x, float y, float w, float h, String name, boolean selected, color colour) {
  boolean isHovered = mouseX >= x && mouseX <= x + w && mouseY >= y && mouseY <= y + h;
  
  // draw the background rectangle
  noStroke(); fill(selected ? colour : (isHovered ? color(black, 36) : color(black, 20)));
  rect(x, y, w, h, 6);

  // draw the icon
  if (types.hasValue(name)) {
    pushMatrix();
      translate(x + 14, y + h / 2);
      drawIcon(name, 6, selected ? white : black, 255);
    popMatrix();
  } else if (places.hasValue(name)) {
    fill(selected ? white : colour);
    ellipse(x + 14, y + h / 2, 10, 10);
  }

  // draw the text
  fill(selected ? white : black); textSize(12); textFont(sansSerif); textAlign(LEFT, CENTER);
  text(name, x + 26, y + h / 2);
}

// function which runs whenever the mouse is clicked
public void mousePressed() {
  // if the mouse was clicked while hovering over a button, set the filter
  for (FilterButton button : filterButtons) {
    if (button.isHovered()) {
      if (button.kind.equals("type")) selectedType = selectedType.equals(button.name) ? "all" : button.name;
      else selectedPlace = selectedPlace.equals(button.name) ? "all" : button.name;
      return;
    }
  }
}

// function to draw an observation card
public void drawCard(Observation observation) {
  // set the card size
  float cardWidth = 300, cardHeight = 200;
  
  // set the coordinates of the card, making sure it doesnt go off-screen
  float x = constrain(mouseX + 18, 20, width - cardWidth - 20);
  float y = constrain(mouseY + 18, 20, height - cardHeight - 20);

  // draw the card background
  fill(white); stroke(black, 36); strokeWeight(2);
  rect(x, y, cardWidth, cardHeight, 10);

  // draw the card info
  textAlign(LEFT, TOP); fill(black); textSize(13); textFont(serif);
  text("#" + observation.id + "  |  " + observation.date + " at " + observation.time + "  |  Scale: " + observation.scale + "/10", x + 14, y + 12);

  // draw the card categories
  fill(getPlaceColour(observation.place)); textSize(12); textFont(sansSerif);
  text("Type: " + observation.type + " • Place: " + observation.place, x + 14, y + 34);

  // draw the card note
  fill(black, 200); textSize(12); textFont(sansSerifItalic);
  text("\"" + observation.note + "\"", x + 14, y + 58, cardWidth - 28, cardHeight - 72);
}

// helper tool to get a colour from the place name
public color getPlaceColour(String p) {
  if (p.equals("street")) return streetColour;
  if (p.equals("flat")) return flatColour;
  if (p.equals("park")) return parkColour;
  if (p.equals("home")) return homeColour;
  return color(black, 160);
}

// function to draw type icon
public void drawIcon(String name, float radius, int colour, float alpha) {
  PShape icon = icons.get(name);
  
  pushStyle();
    icon.disableStyle();
    noStroke(); fill(colour, alpha); shapeMode(CENTER);
    shape(icon, 0, 0, radius * 2, radius * 2);
  popStyle();
}
