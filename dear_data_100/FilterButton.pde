// filter button class
class FilterButton {
  String kind;
  String name;
  float x, y, w, h;

  FilterButton(String kind, String name, float x, float y, float w, float h) {
    this.kind = kind;
    this.name = name;
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
  }

  // helper tool to check if button is hovered over
  boolean isHovered() {
    return mouseX >= x && mouseX <= x + w && mouseY >= y && mouseY <= y + h;
  }
}
