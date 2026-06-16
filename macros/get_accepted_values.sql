{% macro get_accepted_values(column_name) %}

{%  set accepted_values_dict =

    {

    "product_category_name":
        (   'Standard',
            'Premium',
            'Basic',
            'Enterprise',
            'Lite'
        ),

   "team_name":
        (   'Store Lead',
            'Store Operations',
            'Field Operations',
            'Warehouse Lead',
            'Logistics',
            'Support',
            'Quality',
            'Training',
            'Other'
        ),

   "subscription_classification":
        (   'B2C',
            'B2B'
        ),

   "customer_type_name":
        (   'Standard',
            'Premium',
            'Employee',
            'Corporate',
            'Student'
        ),

   "is_deleted":
        (   '0',
            '1'
        ),

   "rating":
        (   '0',
            '1',
            '2',
            '3',
            '4',
            '5'
        ),

   "absence_type":
        (   'Progressive return to work',
            'Sickness not compensated',
            'Quarantine',
            'Sickness due to pregnancy',
            'Sick',
            'Pregnancy / childbirth',
            'Work related accident'
        ),

   "salary_type":
        (   'Fixed salary',
            'Scale salary',
            'Hourly wage'
        ),

   "gender":
        (   'Man',
            'Other',
            'Woman'
        ),

   "department_name":
        (   'Store',
            'Field',
            'Warehouse',
            'Logistics',
            'Connectivity'
        )

   }

%}

{{ return(accepted_values_dict[column_name]) }}

{% endmacro %}
