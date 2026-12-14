package com.example.orderservice;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

@SpringBootApplication
public class OrderApplication {

    public static void main(String[] args) {
        SpringApplication.run(OrderApplication.class, args);
    }
}

@RestController
@RequestMapping("/api/orders")
class OrderController {

    private final OrderService orderService;

    public OrderController(OrderService orderService) {
        this.orderService = orderService;
    }

    @PostMapping("/create")
    public ResponseEntity<OrderService.OrderCreationResult> placeOrder(
            @RequestBody Map<String, Object> request) {

        Long userId = Long.valueOf(
                request.getOrDefault("userId", "1").toString());

        // Common method call
        validateOrderRequest(userId, "CREATE_ORDER");

        String orderNumber = (String) request.getOrDefault(
                "orderNumber", "ORD-" + System.currentTimeMillis());

        List<OrderService.ItemDto> items = List.of(
                new OrderService.ItemDto(
                        "SKU-LAPTOP-01",
                        "MacBook Pro M3",
                        1,
                        new BigDecimal("1999.00")
                ),
                new OrderService.ItemDto(
                        "SKU-MOUSE-02",
                        "Wireless Mouse",
                        1,
                        new BigDecimal("49.99")
                )
        );

        OrderService.OrderCreationResult result =
                orderService.placeOrder(userId, orderNumber, items);

        return ResponseEntity.ok(result);
    }

    @GetMapping("/{id}")
    public ResponseEntity<CustomerOrder> getOrder(@PathVariable Long id) {

        // Common method call
        validateOrderRequest(id, "GET_ORDER");

        return orderService.getOrderById(id)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    @GetMapping("/{id}/items")
    public ResponseEntity<List<OrderItem>> getOrderItems(
            @PathVariable Long id) {

        // Common method call
        validateOrderRequest(id, "GET_ORDER_ITEMS");

        return ResponseEntity.ok(orderService.getItemsForOrder(id));
    }

    @GetMapping("/user/{userId}")
    public ResponseEntity<List<CustomerOrder>> getOrdersByUser(
            @PathVariable Long userId) {

        // Common method call
        validateOrderRequest(userId, "GET_USER_ORDERS");

        return ResponseEntity.ok(orderService.getOrdersByUser(userId));
    }

    /**
     * Common validation method called by all controller methods.
     *
     * Validates the identifier before processing the request.
     */
    private void validateOrderRequest(Long id, String operation) {

        if (id == null || id <= 0) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Invalid ID for operation: " + operation
            );
        }

        System.out.println(
                "Validation successful for operation: "
                        + operation + ", ID: " + id
        );
    }
}
