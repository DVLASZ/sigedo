package com.sigedo.sigedo.model;

import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

@Data
@NoArgsConstructor
public class Pedido {
    private Long idPedido;
    private Long idCliente;
    private String nombreCliente;        // de JOIN con CLIENTE
    private String pedEstado;            // RECIBIDO | EN_CAMINO | ENTREGADO | CANCELADO
    private BigDecimal valorTotal;
    private BigDecimal valorSubtotal;
    private LocalDate fechaSolicitud;
    private String estadoPago;           // PENDIENTE | PAGADO | null si no hay pago
    private List<PedidoProducto> productos; // para vista de detalle
}
