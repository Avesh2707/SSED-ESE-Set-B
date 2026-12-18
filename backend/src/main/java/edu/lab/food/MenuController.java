package edu.lab.food;

import java.util.*;
import java.util.concurrent.CopyOnWriteArrayList;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api")
@CrossOrigin(origins = "*")
public class MenuController {
  private static final Logger log = LoggerFactory.getLogger(MenuController.class);

  private final List<Map<String, Object>> menu = new CopyOnWriteArrayList<>(List.of(
      Map.of("id", 1, "name", "Margherita Pizza", "price", 249),
      Map.of("id", 2, "name", "Veg Burger", "price", 129),
      Map.of("id", 3, "name", "Pasta Alfredo", "price", 199)));

  private final JdbcTemplate jdbcTemplate;
  private volatile boolean tableReady = false;

  public MenuController(ObjectProvider<JdbcTemplate> jdbcTemplateProvider) {
    this.jdbcTemplate = jdbcTemplateProvider.getIfAvailable();
  }

  private void ensureOrdersTable() {
    if (jdbcTemplate == null || tableReady) {
      return;
    }
    synchronized (this) {
      if (tableReady) {
        return;
      }
      jdbcTemplate.execute(
          "CREATE TABLE IF NOT EXISTS food_orders ("
              + "id BIGINT AUTO_INCREMENT PRIMARY KEY, "
              + "order_id VARCHAR(64) NOT NULL, "
              + "items_summary VARCHAR(1024) NOT NULL, "
              + "created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP)");
      tableReady = true;
    }
  }

  @GetMapping("/menu")
  public List<Map<String, Object>> menu(
      @RequestParam(name = "delayMs", required = false, defaultValue = "0") long delayMs)
      throws InterruptedException {
    if (delayMs > 0) {
      Thread.sleep(Math.min(delayMs, 5000L));
    }
    return menu;
  }

  @PostMapping("/orders")
  public Map<String, Object> order(@RequestBody Map<String, Object> body) {
    String orderId = "FOOD-" + System.currentTimeMillis();
    Object items = body.getOrDefault("items", List.of());
    boolean persisted = false;
    try {
      ensureOrdersTable();
      if (jdbcTemplate != null) {
        jdbcTemplate.update(
            "INSERT INTO food_orders (order_id, items_summary) VALUES (?, ?)",
            orderId,
            String.valueOf(items));
        persisted = true;
      }
    } catch (Exception ex) {
      log.warn("Could not persist order {} to MySQL: {}", orderId, ex.getMessage());
    }
    return Map.of(
        "message", "Demo order received",
        "orderId", orderId,
        "items", items,
        "persisted", persisted);
  }

  @GetMapping("/orders")
  public List<Map<String, Object>> listOrders() {
    try {
      ensureOrdersTable();
      if (jdbcTemplate != null) {
        return jdbcTemplate.queryForList(
            "SELECT order_id, items_summary, created_at FROM food_orders ORDER BY id DESC LIMIT 20");
      }
    } catch (Exception ex) {
      log.warn("Could not query orders from MySQL: {}", ex.getMessage());
    }
    return List.of();
  }

  @GetMapping("/health")
  public Map<String, String> health() {
    return Map.of("status", "ok");
  }
}

@RestController
class HealthController {
  @GetMapping("/health")
  public Map<String, String> health() {
    return Map.of("status", "ok");
  }
}
