<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Pedido extends Model
{
    protected $table = 'pedidos';

    /** Desde cada estado, a cuáles se puede pasar. */
    public const TRANSICIONES = [
        'pendiente' => ['confirmado', 'cancelado'],
        'confirmado' => ['enviado', 'cancelado'],
        'enviado' => ['entregado', 'cancelado'],
        'entregado' => [],
        'cancelado' => [],
    ];

    protected $fillable = [
        'codigo', 'cliente_nombre', 'cliente_correo', 'cliente_telefono', 'cliente_documento',
        'entrega', 'direccion', 'distrito', 'referencia', 'pago', 'estado',
        'subtotal', 'envio', 'total', 'notas',
    ];

    protected $casts = [
        'subtotal' => 'float',
        'envio' => 'float',
        'total' => 'float',
    ];

    public function items(): HasMany
    {
        return $this->hasMany(PedidoItem::class);
    }

    public function movimientos(): HasMany
    {
        return $this->hasMany(MovimientoInventario::class);
    }

    public function nombreEstado(): string
    {
        return config("tienda.estados.{$this->estado}", $this->estado);
    }

    public function nombreEntrega(): string
    {
        return config("tienda.entregas.{$this->entrega}", $this->entrega);
    }

    public function nombrePago(): string
    {
        return config("tienda.pagos.{$this->pago}", $this->pago);
    }

    /** Estados a los que este pedido puede pasar ahora. */
    public function siguientesEstados(): array
    {
        return self::TRANSICIONES[$this->estado] ?? [];
    }

    public function puedePasarA(string $estado): bool
    {
        return in_array($estado, $this->siguientesEstados(), true);
    }

    /** Letras y números del código, sin los que se confunden (0/O, 1/I/L). */
    private const ALFABETO = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';

    /**
     * Código nuevo para un pedido, por ejemplo "JBL-7K2QMX".
     *
     * Es aleatorio a propósito: con un número correlativo (JBL-000007) cualquiera
     * podía adivinar los códigos de los demás pedidos.
     */
    public static function codigoNuevo(): string
    {
        do {
            $codigo = 'JBL-';
            for ($i = 0; $i < 6; $i++) {
                $codigo .= self::ALFABETO[random_int(0, strlen(self::ALFABETO) - 1)];
            }
        } while (self::where('codigo', $codigo)->exists());

        return $codigo;
    }
}
