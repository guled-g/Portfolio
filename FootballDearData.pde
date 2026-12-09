//Football Dear DAta Project : showing my meanigful plays on a pitch
// Controls: G = goals, A = assists, P = passes, 0 = all, H = heatmap, R = replay

String fileName = "FootballDearDatav222.csv";   // must match the file in the data folder

ArrayList<Play> plays = new ArrayList<Play>();

// matches the field rect(20,20,560,360)
float pitchX = 20, pitchY = 20, pitchW = 560, pitchH = 360;
float pitchCY = pitchY + pitchH / 2;   // vertical centre of the pitch

String filter = "all";   // which play type is shown (Eliminate)
boolean heat = false;    // heatmap on/off (Adapt)
int startFrame = 0;      // frame the animation (re)started on (Reverse)

void setup() {
  size(600, 490);          // extra space under the pitch for the legend
  randomSeed(1);           // dots land in the same place every run

  // load with no header: columns are read by position
  Table table = loadTable( fileName, "csv");
  if (table == null) {
    println(fileName + " not found in data folder");
    exit();
    return;
  }

  for (TableRow row : table.rows()) {
    if (row.getColumnCount() < 4) continue;
    String num = row.getString(0);
    if (num == null) continue;
    num = num.replace("\uFEFF", "").trim();   // strip hidden BOM character

    // skip the title row, the header row and blank rows
    if (!num.matches("\\d+")) continue;

    plays.add(new Play(
      int(num),
      row.getString(1).trim(),
      row.getString(2).trim(),
      row.getString(3).trim()
    ));
  }

  println("Loaded " + plays.size() + " plays");
}

void draw() {
  background(220);
  drawField();
  drawLines();

  // reveal one play every 10 frames since the animation started
  int visible = min(plays.size(), (frameCount - startFrame) / 10);

  if (heat) drawHeat(visible);

  for (int i = 0; i < visible; i++) {
    plays.get(i).update();
    plays.get(i).display();
  }

  drawLegend(visible);

  // tooltips last so they sit on top
  for (int i = 0; i < visible; i++) {
    if (plays.get(i).isHovered()) {
      plays.get(i).showTooltip();
    }
  }
}

void keyPressed() {
  char k = Character.toLowerCase(key);
  if (k == 'g') filter = "goal";
  if (k == 'a') filter = "assist";
  if (k == 'p') filter = "pass";
  if (k == '0') filter = "all";
  if (k == 'h') heat = !heat;
  if (k == 'r') {
    startFrame = frameCount;                 // restart the reveal
    for (Play p : plays) p.size = 0;         // dots grow in again
  }
}

void drawField() {
  fill(96, 128, 56);
  noStroke();
  rect(20, 20, 560, 360);
}

void drawLines() {
  stroke(255);
  strokeWeight(1);
  noFill();

  line(300, 20, 300, 380);          // halfway line
  ellipse(300, pitchCY, 100, 100);  // centre circle

  fill(255);
  ellipse(300, pitchCY, 3, 3);      // centre spot
  noFill();

  // penalty boxes
  rect(20, pitchCY - 220/2, 94, 220);
  rect(width - 20 - 94, pitchCY - 220/2, 94, 220);

  // six yard boxes
  rect(20, pitchCY - 105/2, 32, 105);
  rect(width - 20 - 32, pitchCY - 105/2, 32, 105);
}

// Heatmap: overlapping translucent circles build up hot spots
void drawHeat(int visible) {
  noStroke();
  fill(255, 60, 0, 35);
  for (int i = 0; i < visible; i++) {
    Play p = plays.get(i);
    if (p.matches()) {
      ellipse(p.x, p.y, 80, 80);
    }
  }
}

void drawLegend(int visible) {
  int goals = 0, assists = 0, passes = 0;
  for (int i = 0; i < visible; i++) {
    String t = plays.get(i).type.toLowerCase();
    if (t.contains("goal")) goals++;
    else if (t.contains("assist")) assists++;
    else if (t.contains("pass")) passes++;
  }

  textSize(12);
  textAlign(LEFT, CENTER);

  drawLegendItem(30,  405, 'c', color(255, 215, 0),   "Goals: " + goals);
  drawLegendItem(150, 405, 't', color(0, 200, 255),   "Assists: " + assists);
  drawLegendItem(290, 405, 's', color(255, 110, 110), "Meaningful passes: " + passes);

  fill(60);
  text("Plays shown: " + visible + "/" + plays.size()
       + "   Showing: " + filter + "   Heatmap: " + (heat ? "on" : "off"), 30, 430);
  textSize(11);
  text("G goals   A assists   P passes   0 all   H heatmap   R replay   (hover a shape)", 30, 454);
}

// shape: 'c' = circle, 't' = triangle, 's' = square
void drawLegendItem(float x, float y, char shape, color c, String label) {
  fill(c);
  stroke(255);
  drawShape(shape, x, y, 12);
  noStroke();
  fill(60);
  text(label, x + 12, y);
}


void drawShape(char shape, float x, float y, float s) {
  if (shape == 'c') {
    ellipse(x, y, s, s);
  } else if (shape == 't') {
    triangle(x, y - s/2, x - s/2, y + s/2, x + s/2, y + s/2);
  } else {
    rect(x - s/2, y - s/2, s, s);
  }
}

class Play {
  int number;
  String type, position, outcome;
  float x, y, size, targetSize;
  color c;
  char shape;

  Play(int number, String type, String position, String outcome) {
    this.number = number;
    this.type = type;
    this.position = position;
    this.outcome = outcome;

    // turn the text position into a random point inside a pitch zone
    float[] zone = zoneFor(position);
    x = pitchX + pitchW * random(zone[0], zone[1]);
    y = pitchY + pitchH * random(zone[2], zone[3]);

    c = colourFor(type);
    shape = shapeFor(type);
    targetSize = 12; 
  }

  
  boolean matches() {
    return filter.equals("all") || type.toLowerCase().contains(filter);
  }

  void update() {
    size = lerp(size, targetSize, 0.1);   // smooth grow-in
  }

  void display() {
    if (!matches()) return;

    // pulsing glow behind goals
    if (shape == 'c') {
      float pulse = 1 + 0.2 * sin(frameCount * 0.1);
      noStroke();
      fill(255, 215, 0, 70);
      ellipse(x, y, size * 2.2 * pulse, size * 2.2 * pulse);
    }

    stroke(255);
    strokeWeight(1);
    fill(c, 220);
    drawShape(shape, x, y, size);
  }

  boolean isHovered() {
    if (!matches()) return false;
    return dist(mouseX, mouseY, x, y) < size / 2 + 2;
  }

  void showTooltip() {
    float tx = min(mouseX + 10, width - 230);
    float ty = max(mouseY - 40, 0);
    noStroke();
    fill(0, 210);
    rect(tx, ty, 220, 36, 4);
    fill(255);
    textSize(11);
    textAlign(LEFT, BASELINE);
    text("#" + number + " " + type, tx + 6, ty + 14);
    text(outcome, tx + 6, ty + 28);
  }
}

// zone as fractions of the pitch: {xMin, xMax, yMin, yMax}
float[] zoneFor(String pos) {
  String p = pos.toLowerCase();

  if (p.contains("outside"))
    return new float[]{0.66, 0.82, 0.25, 0.75};
  if (p.contains("left side penalty box"))
    return new float[]{0.85, 0.98, 0.20, 0.45};
  if (p.contains("penaltybox") || p.contains("penalty box"))
    return new float[]{0.85, 0.98, 0.25, 0.75};
  if (p.contains("cross"))
    return new float[]{0.75, 0.95, 0.03, 0.18};
  if (p.contains("left"))
    return new float[]{0.40, 0.95, 0.03, 0.22};
  if (p.contains("right"))
    return new float[]{0.40, 0.95, 0.78, 0.97};
  if (p.contains("halfway"))
    return new float[]{0.47, 0.53, 0.10, 0.90};
  if (p.contains("center") || p.contains("centre"))
    return new float[]{0.35, 0.65, 0.30, 0.70};

  println("Unmatched position: " + pos);   // spots typos in your data
  return new float[]{0.02, 0.98, 0.02, 0.98};
}

color colourFor(String type) {
  String t = type.toLowerCase();
  if (t.contains("goal"))   return color(255, 215, 0);    // gold
  if (t.contains("assist")) return color(0, 200, 255);    // blue
  if (t.contains("pass"))   return color(255, 110, 110);  // red
  return color(255);
}


char shapeFor(String type) {
  String t = type.toLowerCase();
  if (t.contains("goal"))   return 'c';   // circle
  if (t.contains("assist")) return 't';   // triangle
  return 's';                             // square
}