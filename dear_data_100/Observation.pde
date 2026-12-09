// observation class
class Observation {
  int id;
  String date;
  String time;
  String type;
  String place;
  int scale;
  String note;

  float x, y, radius;

  Observation(int id, String date, String time, String type, String place, int scale, String note) {
    this.id = id;
    this.date = date;
    this.time = time;
    this.type = type;
    this.place = place;
    this.scale = scale;
    this.note = note;
  }

  // helper tool to check if observation is hovered over
  boolean isHovered() {
    return dist(mouseX, mouseY, x, y) <= max(radius, 10);
  }

  // function to draw a line from the center to the observation
  void drawLine(boolean matches, boolean hovered) {
    // skips if line isn't visible
    if (!matches) return;
  
    // get the vector from the center to the observation
    PVector target = new PVector(x - centerX, y - centerY);
    // set the length of the vector to add a margin around the observation
    target.setMag(target.mag() - (radius + 10));
  
    // draw the line
    stroke(black, hovered ? 210 : 36); strokeWeight(hovered ? 2 : 1);
    line(centerX, centerY, centerX + target.x, centerY + target.y);
    
    // draw the circle
    if (hovered) {
      noFill(); stroke(black, 200); strokeWeight(2);
      ellipse(x, y, radius * 2 + 20, radius * 2 + 20);
    }
  }

  // function to draw the observation
  void display(boolean matches, boolean hovered) {
    // get the colour and alpha
    color colour = getPlaceColour(place);
    float alpha = matches ? (hovered ? 255 : 200) : 40;

    // draw the observation
    pushMatrix();
      translate(x, y);
      drawIcon(type, radius, colour, alpha);
    popMatrix();
  }
}
