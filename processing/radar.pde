import processing.serial.*;

Serial port;
float angle = 0;
float distance = 0;
boolean alert = false;

ArrayList<float[]> hits = new ArrayList<float[]>();
String statusText = "IDLE";

int cx, cy, radarR;

void setup() {
  size(700, 500);
  cx = width / 2;
  cy = height - 60; // Base of the radar
  radarR = 380;

  println(Serial.list());
  try {
    port = new Serial(this, Serial.list()[0], 9600);
    port.bufferUntil('\n');
  } catch (Exception e) {
    println("Serial Error: Check connection.");
  }
}

void draw() {
  background(0);

  // --- Draw radar arcs ---
  noFill();
  stroke(0, 180, 60, 80);
  strokeWeight(0.8);
  for (int r = 1; r <= 4; r++) {
    // PI to TWO_PI draws the top half of the circle
    arc(cx, cy, (radarR * r / 4) * 2, (radarR * r / 4) * 2, PI, TWO_PI);
  }

  // --- Draw angle lines ---
  stroke(0, 180, 60, 40);
  for (int a = 0; a <= 180; a += 30) {
    float rad = radians(a); // Simplified mapping
    float x2 = cx + cos(PI + rad) * radarR;
    float y2 = cy + sin(PI + rad) * radarR; // Using PI + rad keeps it in the upper arc
    
    line(cx, cy, x2, y2);
    
    fill(0, 180, 60, 100);
    noStroke();
    textSize(10);
    text(a + "°", x2 + (a < 90 ? -15 : 15), y2 - 5);
  }

  // --- Sweep line ---
  float sweepRad = radians(angle);
  stroke(0, 255, 80, 200);
  strokeWeight(3);
  // Math: cx + cos(180 to 360 degrees) and cy + sin(180 to 360 degrees)
  float sx = cx + cos(PI + sweepRad) * radarR;
  float sy = cy + sin(PI + sweepRad) * radarR; 
  line(cx, cy, sx, sy);

  // Sweep fade trail
  for (int t = 1; t <= 15; t++) {
    float trailRad = radians(angle - (t * 2));
    stroke(0, 200, 60, 150 - (t * 10));
    line(cx, cy, cx + cos(PI + trailRad) * radarR, cy + sin(PI + trailRad) * radarR);
  }

  // --- Detected hits ---
  for (int i = hits.size() - 1; i >= 0; i--) {
    float[] h = hits.get(i);
    float hRad = radians(h[0]);
    float mappedR = map(h[1], 0, 50, 0, radarR);
    
    // Calculate hit position in the upper semicircle
    float hx = cx + cos(PI + hRad) * mappedR;
    float hy = cy + sin(PI + hRad) * mappedR;

    noFill();
    stroke(255, 60, 60, 180);
    ellipse(hx, hy, 15, 15);
    fill(255, 80, 80);
    ellipse(hx, hy, 6, 6);
    
    fill(255, 120, 120);
    text((int)h[1] + "cm", hx + 10, hy - 5);
  }

  // --- UI Elements ---
  stroke(0, 180, 60, 150);
  line(cx - radarR - 20, cy, cx + radarR + 20, cy); // Horizon line

  fill(alert ? color(255, 50, 50) : color(0, 220, 80));
  textAlign(LEFT);
  text("STATUS: " + statusText, 20, height - 20);
  
  fill(0, 180, 60);
  textAlign(RIGHT);
  text("Angle: " + (int)angle + "° | Dist: " + (distance <= 0 || distance > 50 ? "---" : (int)distance + "cm"), width - 20, height - 20);
}

void serialEvent(Serial p) {
  String raw = trim(p.readStringUntil('\n'));
  if (raw == null) return;

  if (raw.equals("IDLE")) { statusText = "IDLE"; alert = false; hits.clear(); return; }
  if (raw.equals("WAKE")) { statusText = "SCANNING"; alert = false; hits.clear(); return; }

  String[] parts = split(raw, ',');
  if (parts[0].equals("ALERT") && parts.length == 3) {
    alert = true;
    statusText = "INTRUDER DETECTED";
    hits.add(new float[]{float(parts[1]), float(parts[2])});
    if (hits.size() > 8) hits.remove(0);
  } else if (parts.length == 2) {
    angle = float(parts[0]);
    distance = float(parts[1]);
    if (!alert) statusText = "SCANNING";
  }
}
