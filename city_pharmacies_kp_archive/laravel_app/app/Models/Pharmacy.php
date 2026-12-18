<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Pharmacy extends Model
{
    protected $table = 'pharmacies';
    protected $primaryKey = 'pharmacy_id';
    public $timestamps = false;

    protected $fillable = ['name', 'address', 'phone', 'is_active'];
}
