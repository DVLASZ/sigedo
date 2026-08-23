package com.sigedo.sigedo.model;

import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDate;

@Data
@NoArgsConstructor
public class Pago {
    private Long idPago;
    private Long idPedido;
    private BigDecimal monto;
    private LocalDate fechaPago;
    private String estadoPago;  // PENDIENTE | PAGADO | RECHAZADO
}
