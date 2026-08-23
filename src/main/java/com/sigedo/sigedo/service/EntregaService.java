package com.sigedo.sigedo.service;

import com.sigedo.sigedo.dao.EntregaDao;
import com.sigedo.sigedo.model.Entrega;
import com.sigedo.sigedo.model.dto.EntregaAsignacionForm;
import com.sigedo.sigedo.model.dto.PagoForm;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

@Service
public class EntregaService {

    @Autowired
    private EntregaDao entregaDao;

    @Autowired
    private JdbcTemplate jdbc;

    public void asignarRepartidor(EntregaAsignacionForm form) {
        Long idPedido = form.getIdPedido();

        if (idPedido == null || form.getIdRepartidor() == null) {
            throw new IllegalArgumentException("Debe seleccionar pedido y repartidor.");
        }

        // 1. Verificar que el pago esté PAGADO antes de asignar
        List<Map<String, Object>> pagoRows = jdbc.queryForList(
            "SELECT PA.estado_pago FROM PAGO PA WHERE PA.id_pedido = ?", idPedido
        );
        if (pagoRows.isEmpty()) {
            throw new IllegalArgumentException(
                "El pedido #" + idPedido + " no tiene pago registrado. " +
                "El cliente debe registrar el pago primero.");
        }
        String estadoPago = (String) pagoRows.get(0).get("ESTADO_PAGO");
        if (!"PAGADO".equals(estadoPago)) {
            throw new IllegalArgumentException(
                "El pago del pedido #" + idPedido + " no esta confirmado.");
        }

        // 2. Auto-seleccionar la primera direccion activa del cliente del pedido
        List<Map<String, Object>> dirRows = jdbc.queryForList(
            "SELECT D.id_direccion FROM DIRECCION_ENTREGA D " +
            "JOIN   PEDIDO P ON P.id_cliente = D.id_cliente " +
            "WHERE  P.id_pedido = ? AND D.activa = 'S' " +
            "ORDER  BY D.id_direccion FETCH FIRST 1 ROW ONLY",
            idPedido
        );
        if (dirRows.isEmpty()) {
            throw new IllegalArgumentException(
                "El cliente del pedido #" + idPedido + " no tiene direcciones de entrega registradas. " +
                "Debe agregar una desde su perfil.");
        }
        Long idDireccion = ((Number) dirRows.get(0).get("ID_DIRECCION")).longValue();

        entregaDao.asignar(idPedido, form.getIdRepartidor(), idDireccion);
    }

    /** Registra el pago y lo confirma automaticamente (sin intervencion del admin). */
    public void registrarPago(PagoForm form) {
        Long idPedido = form.getIdPedido();
        BigDecimal monto = form.getMonto();

        // Validar que el monto cubre el total del pedido
        List<Map<String, Object>> pedidoRows = jdbc.queryForList(
            "SELECT NVL(valor_total, 0) AS valor_total FROM PEDIDO WHERE id_pedido = ?",
            idPedido
        );
        if (pedidoRows.isEmpty()) {
            throw new IllegalArgumentException("No se encontró el pedido #" + idPedido + ".");
        }
        BigDecimal valorTotal = new BigDecimal(pedidoRows.get(0).get("VALOR_TOTAL").toString());
        if (monto == null || monto.compareTo(valorTotal) != 0) {
            String montoStr = monto != null ? monto.toPlainString() : "0";
            String msg = monto != null && monto.compareTo(valorTotal) > 0
                ? "El monto ingresado ($" + montoStr + ") supera el total del pedido ($" +
                  valorTotal.toPlainString() + "). Ingresa el valor exacto."
                : "El monto ingresado ($" + montoStr + ") es menor al total del pedido ($" +
                  valorTotal.toPlainString() + "). Debes pagar el valor exacto.";
            throw new IllegalArgumentException(msg);
        }

        entregaDao.registrarPago(idPedido, monto);
        // Auto-confirmar inmediatamente
        jdbc.update(
            "UPDATE PAGO SET estado_pago = 'PAGADO' " +
            "WHERE  id_pedido = ? AND estado_pago = 'PENDIENTE'",
            idPedido
        );
    }

    /**
     * Confirma el pago de un pedido.
     * Valida que el monto pagado sea >= valor_total del pedido.
     * marcar_pagado recibe id_pago; lo buscamos por id_pedido.
     */
    public void confirmarPago(Long idPedido) {
        List<Map<String, Object>> rows = jdbc.queryForList(
            "SELECT PA.id_pago, PA.monto, NVL(P.valor_total, 0) AS valor_total " +
            "FROM PAGO PA JOIN PEDIDO P ON P.id_pedido = PA.id_pedido " +
            "WHERE PA.id_pedido = ?", idPedido
        );
        if (rows.isEmpty()) {
            throw new IllegalArgumentException(
                "El pedido #" + idPedido + " no tiene pago registrado. Registra el pago primero.");
        }
        Map<String, Object> row = rows.get(0);
        BigDecimal monto      = (BigDecimal) row.get("MONTO");
        BigDecimal valorTotal = (BigDecimal) row.get("VALOR_TOTAL");
        if (monto != null && valorTotal != null && monto.compareTo(valorTotal) < 0) {
            throw new IllegalArgumentException(
                "El monto pagado ($" + monto.toPlainString() +
                ") es menor al total del pedido ($" + valorTotal.toPlainString() +
                "). El cliente debe completar el pago antes de confirmar.");
        }
        Long idPago = ((Number) row.get("ID_PAGO")).longValue();
        entregaDao.confirmarPago(idPago);
    }

    public void marcarEntregado(Long idEntrega) {
        entregaDao.marcarEntregado(idEntrega);
    }

    public void marcarFallido(Long idEntrega, String observacion) {
        entregaDao.marcarFallido(idEntrega, observacion);
    }

    public List<Entrega> misEntregas(Long idRepartidor) {
        return entregaDao.porRepartidor(idRepartidor);
    }

    public List<Entrega> listarTodas() {
        return entregaDao.listarTodas();
    }

    public List<Entrega> pendientesAdmin() {
        return entregaDao.pendientesAdmin();
    }

    /**
     * Devuelve datos de entrega + repartidor + dirección para un pedido.
     * Usado en la vista de detalle del cliente (EN_CAMINO / ENTREGADO).
     * Retorna null si el pedido aún no tiene entrega asignada.
     */
    public Map<String, Object> entregaPorPedido(Long idPedido) {
        List<Map<String, Object>> rows = jdbc.queryForList(
            "SELECT E.id_entrega, E.ent_estado, E.fecha_asignacion, E.fecha_entrega, " +
            "       E.observaciones, " +
            "       R.nombre AS nombre_repartidor, R.telefono AS telefono_repartidor, " +
            "       R.tipo_vehiculo, " +
            "       D.calle, D.barrio, D.ciudad " +
            "FROM   ENTREGA E " +
            "JOIN   REPARTIDOR R         ON R.id_repartidor  = E.id_repartidor " +
            "LEFT JOIN DIRECCION_ENTREGA D ON D.id_direccion = E.id_direccion " +
            "WHERE  E.id_pedido = ?",
            idPedido
        );
        return rows.isEmpty() ? null : rows.get(0);
    }
}
