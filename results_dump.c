/*
 * results_dump.c
 *
 *  Created on: Oct 16, 2026
 *      Author: KristaStacey
 */


#include <stdio.h>

#include "xil_printf.h"
#include "xil_io.h"
#include "xil_types.h"


#define MAILBOX_BASE_ADDR                0x40000000U

#define MAILBOX_TOTAL_COUNT_OFFSET       0xC10U
#define MAILBOX_CORRECT_COUNT_OFFSET     0xC14U
#define MAILBOX_ERROR_COUNT_OFFSET       0xC18U

#define MAILBOX_LATENCY_MIN_US_OFFSET    0xC1CU
#define MAILBOX_LATENCY_MAX_US_OFFSET    0xC20U

#define MAILBOX_LATENCY_SUM_LOW_OFFSET   0xC24U
#define MAILBOX_LATENCY_SUM_HIGH_OFFSET  0xC28U

#define MAILBOX_TOTAL_RUN_US_OFFSET      0xC2CU
#define MAILBOX_TEST_COMPLETE_OFFSET     0xC30U

#define MAILBOX_RECORD_BASE_OFFSET       0xD00U
#define MAILBOX_RECORD_STRIDE            0x10U

#define TEST_IMAGE_COUNT                 100U


void dump_cloud_results(void)
{
    u32 total_count;
    u32 correct_count;
    u32 error_count;

    u32 latency_min_us;
    u32 latency_max_us;

    u32 latency_sum_low;
    u32 latency_sum_high;

    u64 latency_sum_us;

    u32 total_run_us;
    u32 test_complete;

    u64 average_latency_us;

    u32 i;


    test_complete =
        Xil_In32(
            MAILBOX_BASE_ADDR +
            MAILBOX_TEST_COMPLETE_OFFSET
        );


    if (test_complete != 1U)
    {
        xil_printf(
            "\r\nCloud test is not complete.\r\n"
        );

        return;
    }


    total_count =
        Xil_In32(
            MAILBOX_BASE_ADDR +
            MAILBOX_TOTAL_COUNT_OFFSET
        );

    correct_count =
        Xil_In32(
            MAILBOX_BASE_ADDR +
            MAILBOX_CORRECT_COUNT_OFFSET
        );

    error_count =
        Xil_In32(
            MAILBOX_BASE_ADDR +
            MAILBOX_ERROR_COUNT_OFFSET
        );

    latency_min_us =
        Xil_In32(
            MAILBOX_BASE_ADDR +
            MAILBOX_LATENCY_MIN_US_OFFSET
        );

    latency_max_us =
        Xil_In32(
            MAILBOX_BASE_ADDR +
            MAILBOX_LATENCY_MAX_US_OFFSET
        );

    latency_sum_low =
        Xil_In32(
            MAILBOX_BASE_ADDR +
            MAILBOX_LATENCY_SUM_LOW_OFFSET
        );

    latency_sum_high =
        Xil_In32(
            MAILBOX_BASE_ADDR +
            MAILBOX_LATENCY_SUM_HIGH_OFFSET
        );

    latency_sum_us =
        ((u64)latency_sum_high << 32) |
        (u64)latency_sum_low;

    total_run_us =
        Xil_In32(
            MAILBOX_BASE_ADDR +
            MAILBOX_TOTAL_RUN_US_OFFSET
        );


    if (total_count > 0U)
    {
        average_latency_us =
            latency_sum_us /
            (u64)total_count;
    }
    else
    {
        average_latency_us = 0U;
    }


    xil_printf("\r\n");
    xil_printf(
        "========================================\r\n"
    );

    xil_printf(
        "CLOUD MEASUREMENT RESULTS\r\n"
    );

    xil_printf(
        "========================================\r\n"
    );

    xil_printf(
        "Total images     : %lu\r\n",
        (unsigned long)total_count
    );

    xil_printf(
        "Correct          : %lu\r\n",
        (unsigned long)correct_count
    );

    xil_printf(
        "Errors           : %lu\r\n",
        (unsigned long)error_count
    );

    xil_printf(
        "Minimum latency  : %lu us\r\n",
        (unsigned long)latency_min_us
    );

    xil_printf(
        "Maximum latency  : %lu us\r\n",
        (unsigned long)latency_max_us
    );

    xil_printf(
        "Average latency  : %lu us\r\n",
        (unsigned long)average_latency_us
    );

    xil_printf(
        "Total run time   : %lu us\r\n",
        (unsigned long)total_run_us
    );

    xil_printf(
        "========================================\r\n"
    );


    xil_printf("\r\n");

    xil_printf(
        "index,expected,predicted,"
        "correct,error,latency_us,"
        "latency_ticks\r\n"
    );


    for (i = 0U;
         i < TEST_IMAGE_COUNT;
         i++)
    {
        u32 base;

        u32 image_index;
        u32 packed_result;
        u32 latency_us;
        u32 latency_ticks;

        u32 expected;
        u32 predicted;
        u32 correct;
        u32 error;


        base =
            MAILBOX_BASE_ADDR +
            MAILBOX_RECORD_BASE_OFFSET +
            (i * MAILBOX_RECORD_STRIDE);


        image_index =
            Xil_In32(
                base + 0x00U
            );

        packed_result =
            Xil_In32(
                base + 0x04U
            );

        latency_us =
            Xil_In32(
                base + 0x08U
            );

        latency_ticks =
            Xil_In32(
                base + 0x0CU
            );


        expected =
            packed_result &
            0xFFU;

        predicted =
            (packed_result >> 8) &
            0xFFU;

        correct =
            (packed_result >> 16) &
            0xFFU;

        error =
            (packed_result >> 24) &
            0xFFU;


        xil_printf(
            "%lu,%lu,%lu,%lu,%lu,%lu,%lu\r\n",

            (unsigned long)image_index,
            (unsigned long)expected,
            (unsigned long)predicted,
            (unsigned long)correct,
            (unsigned long)error,
            (unsigned long)latency_us,
            (unsigned long)latency_ticks
        );
    }


    xil_printf(
        "\r\nEND RESULTS\r\n"
    );
}
